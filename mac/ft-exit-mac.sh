#!/bin/sh
# Flying Tomato macOS Exit Host Profile (§11.6 + Decision 2):
#   Applies/verifies BSD Packet Filter (pf) filter anchor `/etc/pf.anchors/com.flyingtomato.exit`,
#   port-80->noticePort rdr anchor `/etc/pf.anchors/com.flyingtomato.exit.nat` (so Node never runs as root),
#   macOS Application Firewall stealth mode, IPv6 temporary egress rotation (Δ = 600s, L_max = 7200s),
#   and a tightly-scoped read-only sudoers rule so the unprivileged node can self-verify pf rules every round.
#
# Usage:
#   sudo ./mac/ft-exit-mac.sh --apply       --mode private|public [--i2p-port 14567] [--notice-port 8080] [--allow-ssh]
#   sudo ./mac/ft-exit-mac.sh --verify      --mode private|public [--i2p-port 14567]
#        ./mac/ft-exit-mac.sh --print-rules --mode private|public [--i2p-port 14567] [--allow-ssh]
#        ./mac/ft-exit-mac.sh --print-rdr   [--notice-port 8080]
#   sudo ./mac/ft-exit-mac.sh --remove
set -eu

ACTION=""
MODE="private"
I2P_PORT="0"
NOTICE_PORT="8080"
ALLOW_SSH="0"
SERVICE_USER="_flyingtomato"

ANCHOR_NAME="com.flyingtomato.exit"
RDR_ANCHOR="com.flyingtomato.exit.nat"
ANCHOR_FILE="/etc/pf.anchors/${ANCHOR_NAME}"
RDR_FILE="/etc/pf.anchors/${RDR_ANCHOR}"
PF_CONF="/etc/pf.conf"
SUDOERS_FILE="/etc/sudoers.d/flyingtomato-pf-verify"

need_arg() {
  if [ "$#" -lt 2 ] || [ -z "$2" ]; then
    echo "Option $1 requires a value." >&2
    exit 2
  fi
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --apply) ACTION="apply"; shift ;;
    --verify) ACTION="verify"; shift ;;
    --print-rules) ACTION="print"; shift ;;
    --print-rdr) ACTION="print-rdr"; shift ;;
    --remove) ACTION="remove"; shift ;;
    --mode) need_arg "$@"; MODE="$2"; shift 2 ;;
    --i2p-port) need_arg "$@"; I2P_PORT="$2"; shift 2 ;;
    --notice-port) need_arg "$@"; NOTICE_PORT="$2"; shift 2 ;;
    --allow-ssh) ALLOW_SSH="1"; shift ;;
    --service-user) need_arg "$@"; SERVICE_USER="$2"; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

if [ -z "$ACTION" ]; then
  echo "Usage: $0 --apply|--verify|--print-rules|--print-rdr|--remove --mode private|public [--i2p-port PORT] [--notice-port 8080] [--allow-ssh]" >&2
  exit 2
fi

if [ "$MODE" != "private" ] && [ "$MODE" != "public" ]; then
  echo "Mode must be private or public." >&2
  exit 2
fi

case "$I2P_PORT" in
  ""|*[!0-9]*) echo "Invalid --i2p-port '$I2P_PORT' (must be digits)." >&2; exit 2 ;;
esac
case "$NOTICE_PORT" in
  ""|*[!0-9]*) echo "Invalid --notice-port '$NOTICE_PORT' (must be digits)." >&2; exit 2 ;;
esac
if [ "$NOTICE_PORT" -lt 1024 ] || [ "$NOTICE_PORT" -gt 65535 ]; then
  echo "Invalid --notice-port '$NOTICE_PORT' (must be 1024..65535)." >&2
  exit 2
fi
case "$SERVICE_USER" in
  ""|*[!A-Za-z0-9_.-]*) echo "Invalid --service-user '$SERVICE_USER'." >&2; exit 2 ;;
esac

if [ "$MODE" = "public" ] && [ "$ACTION" != "remove" ] && [ "$ACTION" != "print-rdr" ]; then
  if [ "$I2P_PORT" -lt 1024 ] || [ "$I2P_PORT" -gt 65535 ]; then
    echo "Public exits require a fixed reachable I2P transport port (--i2p-port 1024..65535)." >&2
    exit 2
  fi
elif [ "$I2P_PORT" -ne 0 ] && { [ "$I2P_PORT" -lt 1024 ] || [ "$I2P_PORT" -gt 65535 ]; }; then
  echo "Invalid --i2p-port '$I2P_PORT' (must be 0 or 1024..65535)." >&2
  exit 2
fi

# Valid anchor syntax for `pfctl -nf` (uses `pass quick on lo0 all`, not main-file-only `set skip on lo0`).
render_pf() {
  cat <<EOF
# Flying Tomato macOS Silent Exit Filter Anchor (${ANCHOR_NAME})
pass quick on lo0 all
block drop in all
pass out all keep state
pass in inet6 proto ipv6-icmp icmp6-type { neighbrsol, neighbradv, routeradv, unreach, toobig, timex, paramprob } keep state
EOF
  if [ "$ALLOW_SSH" = "1" ]; then
    echo "pass in proto tcp to port 22 keep state"
  fi
  if [ "$MODE" = "public" ]; then
    cat <<EOF
pass in proto tcp to port ${I2P_PORT} keep state
pass in proto udp to port ${I2P_PORT} keep state
pass in proto tcp to port 80 keep state
EOF
  elif [ "$I2P_PORT" -ge 1024 ] && [ "$I2P_PORT" -le 65535 ]; then
    cat <<EOF
pass in proto tcp to port ${I2P_PORT} keep state
pass in proto udp to port ${I2P_PORT} keep state
EOF
  fi
}

render_rdr() {
  cat <<EOF
# Flying Tomato macOS Public Exit Port-80 Redirect Anchor (${RDR_ANCHOR})
rdr pass inet proto tcp from any to any port 80 -> 127.0.0.1 port ${NOTICE_PORT}
rdr pass inet6 proto tcp from any to any port 80 -> ::1 port ${NOTICE_PORT}
EOF
}

if [ "$ACTION" = "print" ]; then
  render_pf
  exit 0
fi

if [ "$ACTION" = "print-rdr" ]; then
  render_rdr
  exit 0
fi

if [ "$ACTION" = "remove" ]; then
  if command -v pfctl >/dev/null 2>&1; then
    pfctl -a "$ANCHOR_NAME" -F all 2>/dev/null || true
    pfctl -a "$RDR_ANCHOR" -F all 2>/dev/null || true
  fi
  rm -f "$ANCHOR_FILE" "$RDR_FILE" "$SUDOERS_FILE"
  echo "Removed macOS pf anchors (${ANCHOR_NAME}, ${RDR_ANCHOR})."
  exit 0
fi

if [ "$ACTION" = "apply" ]; then
  # macOS BSD sysctl hardening: ignore broadcast ICMP, enable IPv6 temporary egress rotation (Δ=600s, L_max=7200s)
  sysctl -w net.inet.icmp.bmcastecho=0 >/dev/null 2>&1 || true
  sysctl -w net.inet.icmp.drop_redirect=1 >/dev/null 2>&1 || true
  sysctl -w net.inet6.ip6.use_tempaddr=1 >/dev/null 2>&1 || true
  sysctl -w net.inet6.ip6.prefer_tempaddr=1 >/dev/null 2>&1 || true
  sysctl -w net.inet6.ip6.temppltime=600 >/dev/null 2>&1 || true
  sysctl -w net.inet6.ip6.tempvltime=7200 >/dev/null 2>&1 || true

  # Enable macOS Application Firewall stealth mode (silent ping / unsolicited drop)
  if [ -x /usr/libexec/ApplicationFirewall/socketfilterfw ]; then
    /usr/libexec/ApplicationFirewall/socketfilterfw --setstealthmode on >/dev/null 2>&1 || true
  fi

  mkdir -p /etc/pf.anchors
  render_pf >"$ANCHOR_FILE"
  chmod 600 "$ANCHOR_FILE"
  pfctl -nf "$ANCHOR_FILE"

  if [ "$MODE" = "public" ]; then
    render_rdr >"$RDR_FILE"
    chmod 600 "$RDR_FILE"
    pfctl -nf "$RDR_FILE"
  else
    rm -f "$RDR_FILE"
  fi

  # Register anchors cleanly inside /etc/pf.conf if missing (preserving pf section order: rdr-anchor before anchor)
  if [ -f "$PF_CONF" ]; then
    if [ "$MODE" = "public" ] && ! grep -q "rdr-anchor \"${RDR_ANCHOR}\"" "$PF_CONF"; then
      TMP_PF="$(mktemp)"
      awk -v rdr="rdr-anchor \"${RDR_ANCHOR}\"\nload anchor \"${RDR_ANCHOR}\" from \"${RDR_FILE}\"" '
        !done && /^anchor / { print rdr; done=1 }
        { print }
        END { if (!done) print rdr }
      ' "$PF_CONF" >"$TMP_PF"
      cat "$TMP_PF" >"$PF_CONF"
      rm -f "$TMP_PF"
    fi
    if ! grep -q "anchor \"${ANCHOR_NAME}\"" "$PF_CONF"; then
      {
        echo ""
        echo "# Flying Tomato Exit Firewall"
        echo "anchor \"${ANCHOR_NAME}\""
        echo "load anchor \"${ANCHOR_NAME}\" from \"${ANCHOR_FILE}\""
      } >>"$PF_CONF"
    fi
  fi

  pfctl -f "$PF_CONF" 2>/dev/null || true
  pfctl -a "$ANCHOR_NAME" -f "$ANCHOR_FILE"
  if [ "$MODE" = "public" ]; then
    pfctl -a "$RDR_ANCHOR" -f "$RDR_FILE"
  else
    pfctl -a "$RDR_ANCHOR" -F all 2>/dev/null || true
  fi
  pfctl -E >/dev/null 2>&1 || true

  # Allow unprivileged full-node user read-only pf verification (`verifyLiveHostProfile()` every round)
  if [ -d /etc/sudoers.d ]; then
    CALLER="${SUDO_USER:-}"
    case "$CALLER" in
      ""|*[!A-Za-z0-9_.-]*) CALLER="" ;;
    esac
    {
      echo "# Flying Tomato read-only pf anchor verification (strictly -sr read-only)"
      echo "${SERVICE_USER} ALL=(root) NOPASSWD: /sbin/pfctl -a ${ANCHOR_NAME} -sr"
      if [ -n "$CALLER" ] && [ "$CALLER" != "$SERVICE_USER" ]; then
        echo "${CALLER} ALL=(root) NOPASSWD: /sbin/pfctl -a ${ANCHOR_NAME} -sr"
      fi
    } >"$SUDOERS_FILE"
    chmod 440 "$SUDOERS_FILE"
    visudo -cf "$SUDOERS_FILE" >/dev/null 2>&1 || rm -f "$SUDOERS_FILE"
  fi

  echo "Applied macOS pf silent exit profile (mode=${MODE}, i2p_port=${I2P_PORT}, notice_port=${NOTICE_PORT}, allow_ssh=${ALLOW_SSH})."
  exit 0
fi

if [ "$ACTION" = "verify" ]; then
  OK=1
  if ! command -v pfctl >/dev/null 2>&1; then
    echo "FAIL: pfctl not found (run on macOS)." >&2
    exit 1
  fi
  OUT="$(pfctl -a "$ANCHOR_NAME" -sr 2>/dev/null || true)"
  echo "$OUT" | grep -q "block drop in all" || { echo "FAIL: pf anchor ${ANCHOR_NAME} missing 'block drop in all'" >&2; OK=0; }
  if [ "$MODE" = "public" ]; then
    echo "$OUT" | grep -Eq "proto tcp.*port = (80|http)([^0-9a-zA-Z]|$)" || { echo "FAIL: pf anchor missing port 80 notice rule" >&2; OK=0; }
    echo "$OUT" | grep -q "proto tcp.*port = ${I2P_PORT}" || { echo "FAIL: pf anchor missing NTCP2 TCP port ${I2P_PORT}" >&2; OK=0; }
    echo "$OUT" | grep -q "proto udp.*port = ${I2P_PORT}" || { echo "FAIL: pf anchor missing SSU2 UDP port ${I2P_PORT}" >&2; OK=0; }
  fi
  [ "$OK" = "1" ] && echo "OK: macOS pf silent exit profile verified (mode=${MODE})." && exit 0
  exit 1
fi
