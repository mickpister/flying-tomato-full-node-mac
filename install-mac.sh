#!/bin/sh
# Flying Tomato Full-Node Installer for macOS Desktop & Headless Mac Server.
# Supports Apple Silicon (arm64) and Intel (x86_64) Macs.
#
# Interactive prompts (or non-interactive flags) for:
#   - Profile: Mac Desktop (with GUI) | Mac Desktop (GUI disabled) | Mac Server (headless unprivileged _flyingtomato LaunchDaemon)
#   - Network: Live (mainnet) | Testnet (sandbox)
#   - Exit mode: Standard (none) | Private exit | Public exit (Decisions 1 & 2 + macOS pf firewall + port-80 rdr)
set -eu
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

CONFIRM_PHRASE="ANYONE MAY USE THIS MACHINE'S ADDRESS AND I WILL BE HELD RESPONSIBLE FOR IT"
SERVICE_USER="_flyingtomato"

MODE=""
GUI=""
NETWORK=""
EXIT_MODE=""
FAMILIES=""
I2P_PORT=""
I2P_TRANSIT=""
ABUSE_CONTACT=""
CONFIRM_INPUT=""
APPLY_FIREWALL=""
ALLOW_SSH=""
GUI_PORT="8788"
NOTICE_PORT="8080"
INSTALL_DIR=""
DATA_DIR=""
PLIST_DIR=""
WITH_VM="0"
DEBIAN_RELEASE="bookworm"
DRY_RUN="0"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --mode) MODE="${2:-}"; shift 2 ;;
    --gui) GUI="${2:-}"; shift 2 ;;
    --no-gui|--headless) GUI="no"; shift ;;
    --with-vm) WITH_VM="1"; shift ;;
    --debian-release) DEBIAN_RELEASE="${2:-bookworm}"; shift 2 ;;
    --network) NETWORK="${2:-}"; shift 2 ;;
    --exit) EXIT_MODE="${2:-}"; shift 2 ;;
    --families) FAMILIES="${2:-}"; shift 2 ;;
    --i2p-port) I2P_PORT="${2:-}"; shift 2 ;;
    --transit) I2P_TRANSIT="${2:-}"; shift 2 ;;
    --abuse) ABUSE_CONTACT="${2:-}"; shift 2 ;;
    --confirm-phrase) CONFIRM_INPUT="${2:-}"; shift 2 ;;
    --apply-firewall) APPLY_FIREWALL="${2:-}"; shift 2 ;;
    --allow-ssh) ALLOW_SSH="yes"; shift ;;
    --gui-port) GUI_PORT="${2:-8788}"; shift 2 ;;
    --notice-port) NOTICE_PORT="${2:-8080}"; shift 2 ;;
    --install-dir) INSTALL_DIR="${2:-}"; shift 2 ;;
    --data-dir) DATA_DIR="${2:-}"; shift 2 ;;
    --plist-dir) PLIST_DIR="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN="1"; shift ;;
    -h|--help)
      cat <<EOF
Usage: ./install-mac.sh [options]
  --mode desktop|server         Install as Mac Desktop LaunchAgent or Mac Server unprivileged LaunchDaemon
  --gui yes|no                  Enable or disable the localhost macOS Desktop GUI (default: yes for desktop, no for server)
  --headless, --no-gui          Headless server mode: disables & truncates GUI files and skips .app bundle (TOMATO_GUI=0)
  --with-vm                     One-click install open-source vfkit/QEMU HVF, OpenVPN & WireGuard for encrypted Debian VM
  --debian-release bookworm|trixie  Debian Cloud image release for encrypted VM (default: bookworm)
  --network live|mainnet|testnet  Select Live (mainnet) or Testnet (sandbox)
  --exit none|private|public    Exit relay mode (default: none — zero inbound ports)
  --families v4|v6|v4,v6        Address family for public exit (Decision 1)
  --i2p-port PORT               Fixed reachable I2P transport port (NTCP2+SSU2, Decision 2)
  --transit true|false          Relay I2P transit tunnels (default: false, Decision 2)
  --abuse CONTACT               Public exit abuse contact (§11.7)
  --confirm-phrase TEXT         Non-interactive public exit legal confirmation phrase
  --apply-firewall yes|no       Apply macOS BSD pf + sysctl silent host profile (mac/ft-exit-mac.sh)
  --allow-ssh                   Keep TCP port 22 open in pf firewall (recommended for remote Mac Servers)
  --gui-port PORT               Localhost GUI port (default: 8788, bound strictly to 127.0.0.1)
  --notice-port PORT            Local unprivileged notice port redirected from port 80 via pf (default: 8080)
  --install-dir PATH            Target install directory
  --data-dir PATH               Data directory override
  --plist-dir PATH              Output directory for generated launchd plist(s)
  --dry-run                     Generate plists & config without installing Homebrew or loading launchd
EOF
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

resolve_node_bin() {
  for cand in \
    "${TOMATO_NODE_BIN:-}" \
    "/opt/homebrew/opt/node@22/bin/node" \
    "/opt/homebrew/bin/node" \
    "/usr/local/opt/node@22/bin/node" \
    "/usr/local/bin/node" \
    "$(command -v node 2>/dev/null || true)"; do
    if [ -n "$cand" ] && [ -x "$cand" ]; then
      echo "$cand"
      return 0
    fi
  done
  echo "/opt/homebrew/bin/node"
}

resolve_i2pd_bin() {
  for cand in \
    "${TOMATO_I2PD_BIN:-}" \
    "/opt/homebrew/bin/i2pd" \
    "/usr/local/bin/i2pd" \
    "$(command -v i2pd 2>/dev/null || true)"; do
    if [ -n "$cand" ] && [ -x "$cand" ]; then
      echo "$cand"
      return 0
    fi
  done
  echo "/opt/homebrew/bin/i2pd"
}

ensure_mac_service_user() {
  if id "$SERVICE_USER" >/dev/null 2>&1; then
    return 0
  fi
  UID_CAND=289
  while dscl . -list /Users UniqueID 2>/dev/null | awk '{print $2}' | grep -qx "$UID_CAND"; do
    UID_CAND=$((UID_CAND + 1))
  done
  sudo dscl . -create "/Groups/${SERVICE_USER}"
  sudo dscl . -create "/Groups/${SERVICE_USER}" PrimaryGroupID "$UID_CAND"
  sudo dscl . -create "/Users/${SERVICE_USER}"
  sudo dscl . -create "/Users/${SERVICE_USER}" UserShell /usr/bin/false
  sudo dscl . -create "/Users/${SERVICE_USER}" RealName "Flying Tomato Node Daemon"
  sudo dscl . -create "/Users/${SERVICE_USER}" UniqueID "$UID_CAND"
  sudo dscl . -create "/Users/${SERVICE_USER}" PrimaryGroupID "$UID_CAND"
  sudo dscl . -create "/Users/${SERVICE_USER}" NFSHomeDirectory /var/empty
  sudo dscl . -create "/Users/${SERVICE_USER}" IsHidden 1
}

echo "=== Flying Tomato Full-Node macOS Setup ==="

# 1. Profile selection: Mac Desktop (GUI) | Mac Desktop (Headless) | Mac Server (LaunchDaemon)
if [ -z "$MODE" ]; then
  printf "\nSelect macOS installation profile:\n"
  printf "  [1] Mac Desktop — Full Node + macOS GUI Control Center & .app (default)\n"
  printf "  [2] Mac Desktop — Headless (GUI disabled)\n"
  printf "  [3] Mac Server  — Headless unprivileged LaunchDaemon at boot (GUI disabled)\n"
  printf "Choice [1]: "
  read -r PROF_ANS || PROF_ANS=""
  case "$PROF_ANS" in
    2) MODE="desktop"; GUI="no" ;;
    3|server) MODE="server"; GUI="${GUI:-no}" ;;
    *) MODE="desktop"; GUI="${GUI:-yes}" ;;
  esac
fi

if [ "$MODE" != "desktop" ] && [ "$MODE" != "server" ]; then
  echo "Invalid --mode '$MODE' (expected desktop or server)." >&2
  exit 2
fi

if [ -z "$GUI" ]; then
  if [ "$MODE" = "server" ]; then GUI="no"; else GUI="yes"; fi
fi

case "$GUI" in
  yes|YES|true|1|on) GUI_BOOL="true" ;;
  no|NO|false|0|off) GUI_BOOL="false" ;;
  *) echo "Invalid --gui '$GUI' (expected yes or no)." >&2; exit 2 ;;
esac

# 2. Network selection: Live vs Testnet
if [ -z "$NETWORK" ]; then
  printf "\nSelect network:\n  [1] Live (mainnet)\n  [2] Testnet (sandbox)\nChoice [1]: "
  read -r NET_ANS || NET_ANS=""
  case "$NET_ANS" in
    2|testnet|TESTNET|t|T) NETWORK="testnet" ;;
    *) NETWORK="live" ;;
  esac
fi

if [ "$NETWORK" = "mainnet" ]; then
  NETWORK="live"
fi

if [ "$NETWORK" != "live" ] && [ "$NETWORK" != "testnet" ]; then
  echo "Invalid --network '$NETWORK' (expected live, mainnet, or testnet)." >&2
  exit 2
fi

# 3. Opt-in Exit Mode
if [ -z "$EXIT_MODE" ]; then
  printf "\nSelect exit relay mode:\n"
  printf "  [1] Standard node — no exit relay, zero inbound ports (default)\n"
  printf "  [2] Private exit  — owner's containers only, silent macOS pf firewall\n"
  printf "  [3] Public exit   — opt-in pool, requires reachable I2P port & port 80 notice\n"
  printf "Choice [1]: "
  read -r EXIT_ANS || EXIT_ANS=""
  case "$EXIT_ANS" in
    2|private) EXIT_MODE="private" ;;
    3|public) EXIT_MODE="public" ;;
    *) EXIT_MODE="none" ;;
  esac
fi

if [ "$EXIT_MODE" != "none" ] && [ "$EXIT_MODE" != "private" ] && [ "$EXIT_MODE" != "public" ]; then
  echo "Invalid --exit '$EXIT_MODE' (expected none, private, or public)." >&2
  exit 2
fi

if [ "$EXIT_MODE" = "private" ]; then
  if [ "$DRY_RUN" = "0" ] && [ -t 0 ]; then
    cat <<'EOF'

PRIVATE EXIT WARNING:
Only your own containers can use this exit, and they must prove they belong to you on every connection.
Sites you reach will see this machine's address. Everything that leaves here is attributable to you,
including anything malware on one of your own machines sends. This machine will not answer pings or
unsolicited connections.
EOF
    printf "Use this machine as my private exit? [y/N]: "
    read -r PRIV_OK || PRIV_OK=""
    case "$PRIV_OK" in y|Y|yes|YES) ;; *) echo "Aborted."; exit 1 ;; esac
  fi
  FAMILIES="${FAMILIES:-v4}"
  I2P_PORT="${I2P_PORT:-0}"
  I2P_TRANSIT="${I2P_TRANSIT:-false}"
elif [ "$EXIT_MODE" = "public" ]; then
  if [ -z "$FAMILIES" ]; then
    printf "\nAddress family for public exit (Decision 1):\n  [1] IPv4 only\n  [2] IPv6 only\n  [3] Both IPv4 and IPv6\nChoice [1]: "
    read -r FAM_ANS || FAM_ANS=""
    case "$FAM_ANS" in
      2|v6) FAMILIES="v6" ;;
      3|both|v4,v6) FAMILIES="v4,v6" ;;
      *) FAMILIES="v4" ;;
    esac
  fi
  case "$FAMILIES" in
    v4|v6|v4,v6) ;;
    *) echo "Invalid --families '$FAMILIES' (expected v4, v6, or v4,v6)." >&2; exit 2 ;;
  esac
  if [ -z "$I2P_PORT" ]; then
    printf "Fixed reachable I2P transport port (TCP NTCP2 + UDP SSU2) [14567]: "
    read -r PORT_ANS || PORT_ANS=""
    I2P_PORT="${PORT_ANS:-14567}"
  fi
  case "$I2P_PORT" in
    ""|*[!0-9]*) echo "Invalid --i2p-port '$I2P_PORT' (must be 1024..65535)." >&2; exit 2 ;;
  esac
  if [ "$I2P_PORT" -lt 1024 ] || [ "$I2P_PORT" -gt 65535 ]; then
    echo "Invalid --i2p-port '$I2P_PORT' (must be 1024..65535)." >&2
    exit 2
  fi
  if [ -z "$I2P_TRANSIT" ]; then
    printf "Also relay I2P transit tunnels (notransit=false)? [y/N]: "
    read -r TR_ANS || TR_ANS=""
    case "$TR_ANS" in y|Y|yes|YES) I2P_TRANSIT="true" ;; *) I2P_TRANSIT="false" ;; esac
  fi
  case "$I2P_TRANSIT" in
    true|false) ;;
    *) echo "Invalid --transit '$I2P_TRANSIT' (expected true or false)." >&2; exit 2 ;;
  esac
  if [ -z "$ABUSE_CONTACT" ]; then
    printf "Abuse contact for port 80 exit notice (required): "
    read -r ABUSE_CONTACT || ABUSE_CONTACT=""
  fi
  if [ -z "$ABUSE_CONTACT" ]; then
    echo "An abuse contact is required to run a public exit relay." >&2
    exit 2
  fi
  case "$ABUSE_CONTACT" in
    *[\$\`\"\'\\\;\|\&\<\>\(\)]*|*"
"*)
      echo "Invalid --abuse contact (contains forbidden characters)." >&2
      exit 2
      ;;
  esac
  if [ "$DRY_RUN" = "0" ]; then
    if [ -n "$CONFIRM_INPUT" ]; then
      if [ "$CONFIRM_INPUT" != "$CONFIRM_PHRASE" ]; then
        echo "Confirmation phrase did not match. Aborted." >&2
        exit 1
      fi
    elif [ -t 0 ]; then
      cat <<'EOF'

PUBLIC EXIT WARNING:
Anyone in the network may reach the internet through your machine. Sites will see your address,
not theirs. Nobody, including you, can tell who sent a connection.
- Your machine must show a public notice on port 80 saying it is a Flying Tomato exit relay.
- Your machine must accept I2P connections on its transport port (NTCP2 + SSU2).
- Turning this off stops new connections within 10 minutes; pinned streams drain within 2 hours.
EOF
      case ",$FAMILIES," in *,v4,*) echo "- IPv4: Your machine has one fixed address that anyone who sees it can find again." ;; esac
      case ",$FAMILIES," in *,v6,*) echo "- IPv6: The address changes every 10 minutes, but your provider can still identify you from the address block." ;; esac
      printf "\nType exactly to confirm:\n  %s\n> " "$CONFIRM_PHRASE"
      read -r TYPED || TYPED=""
      if [ "$TYPED" != "$CONFIRM_PHRASE" ]; then
        echo "Confirmation phrase did not match. Aborted." >&2
        exit 1
      fi
    else
      echo "Non-interactive public exit requires --confirm-phrase matching the exact confirmation text." >&2
      exit 2
    fi
  fi
else
  FAMILIES="v4"
  I2P_PORT="0"
  I2P_TRANSIT="false"
fi

if [ -n "$APPLY_FIREWALL" ]; then
  case "$APPLY_FIREWALL" in
    yes|YES|y|Y|no|NO|n|N) ;;
    *) echo "Invalid --apply-firewall '$APPLY_FIREWALL' (expected yes or no)." >&2; exit 2 ;;
  esac
fi

# Resolve default paths for Desktop vs Mac Server
if [ -z "$INSTALL_DIR" ]; then
  if [ "$MODE" = "server" ]; then INSTALL_DIR="/opt/flying-tomato-node"; else INSTALL_DIR="$SCRIPT_DIR"; fi
fi
if [ -z "$DATA_DIR" ]; then
  if [ "$MODE" = "server" ]; then
    DATA_DIR="/Library/Application Support/FlyingTomato/${NETWORK}"
  else
    DATA_DIR="${HOME}/Library/Application Support/FlyingTomato/${NETWORK}"
  fi
fi
if [ -z "$PLIST_DIR" ]; then
  if [ "$MODE" = "server" ]; then PLIST_DIR="/Library/LaunchDaemons"; else PLIST_DIR="${HOME}/Library/LaunchAgents"; fi
fi
if [ "$MODE" = "server" ]; then
  LOG_DIR="/Library/Logs/FlyingTomato/${NETWORK}"
else
  LOG_DIR="${HOME}/Library/Logs/FlyingTomato/${NETWORK}"
fi

# 4. Install dependencies on macOS via Homebrew (skipped in --dry-run)
if [ "$DRY_RUN" = "0" ]; then
  if [ "$(uname -s)" != "Darwin" ]; then
    echo "install-mac.sh is strictly for native macOS (Darwin). Use --dry-run to preview launchd plists off-host." >&2
    exit 1
  fi
  if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew not found. Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    if [ -x /opt/homebrew/bin/brew ]; then eval "$(/opt/homebrew/bin/brew shellenv)"; fi
    if [ -x /usr/local/bin/brew ]; then eval "$(/usr/local/bin/brew shellenv)"; fi
  fi
  NODE_CHECK="$(resolve_node_bin)"
  if [ ! -x "$NODE_CHECK" ]; then
    brew install node
  fi
  I2PD_CHECK="$(resolve_i2pd_bin)"
  if [ ! -x "$I2PD_CHECK" ]; then
    brew install i2pd
  fi

  NODE_BIN="$(resolve_node_bin)"
  NPM_BIN="$(dirname "$NODE_BIN")/npm"
  [ -x "$NPM_BIN" ] || NPM_BIN="npm"

  if [ "$MODE" = "server" ] && [ "$INSTALL_DIR" != "$SCRIPT_DIR" ]; then
    sudo mkdir -p "$INSTALL_DIR"
    if [ "$GUI_BOOL" = "0" ]; then
      sudo rsync -a --exclude .git --exclude node_modules --exclude gui --exclude mac/FlyingTomatoApp.swift "$SCRIPT_DIR/" "$INSTALL_DIR/"
      sudo rm -rf "${INSTALL_DIR}/gui" "${INSTALL_DIR}/mac/FlyingTomatoApp.swift"
    else
      sudo rsync -a --exclude .git --exclude node_modules "$SCRIPT_DIR/" "$INSTALL_DIR/"
    fi
    (cd "$INSTALL_DIR" && sudo "$NPM_BIN" install --omit=dev)
  else
    if [ "$GUI_BOOL" = "0" ]; then
      rm -rf "${INSTALL_DIR}/gui"
    fi
    "$NPM_BIN" install --omit=dev
  fi
fi

NODE_BIN="$(resolve_node_bin)"
I2PD_BIN="$(resolve_i2pd_bin)"

# 5. Render launchd plists via mac/launchd.mjs
mkdir -p "$PLIST_DIR"
NODE_PLIST="${PLIST_DIR}/com.flyingtomato.node.${NETWORK}.plist"
GUI_PLIST="${PLIST_DIR}/com.flyingtomato.gui.${NETWORK}.plist"
PF_PLIST="${PLIST_DIR}/com.flyingtomato.pf.plist"

FT_MODE="$MODE" FT_NET="$NETWORK" FT_INST="$INSTALL_DIR" FT_DATA="$DATA_DIR" FT_LOGS="$LOG_DIR" \
  FT_NODE="$NODE_BIN" FT_I2PD="$I2PD_BIN" FT_GUI="$GUI_BOOL" FT_GUI_PORT="$GUI_PORT" \
  FT_EXIT="$EXIT_MODE" FT_FAMS="$FAMILIES" FT_I2P_PORT="$I2P_PORT" FT_TRANSIT="$I2P_TRANSIT" \
  FT_NOTICE_PORT="$NOTICE_PORT" FT_ABUSE="$ABUSE_CONTACT" FT_ALLOW_SSH="$ALLOW_SSH" \
  FT_NODE_PLIST="$NODE_PLIST" FT_GUI_PLIST="$GUI_PLIST" FT_PF_PLIST="$PF_PLIST" \
  "$NODE_BIN" -e '
import fs from "node:fs";
import { renderNodePlist, renderGuiPlist, renderPfBootPlist } from "./mac/launchd.mjs";
const cfg = {
  mode: process.env.FT_MODE,
  network: process.env.FT_NET,
  installDir: process.env.FT_INST,
  dataDir: process.env.FT_DATA,
  logDir: process.env.FT_LOGS,
  nodeBin: process.env.FT_NODE,
  i2pdBin: process.env.FT_I2PD,
  guiEnabled: process.env.FT_GUI === "true",
  guiPort: Number(process.env.FT_GUI_PORT) || 8788,
  exitMode: process.env.FT_EXIT,
  families: process.env.FT_FAMS,
  i2pPort: Number(process.env.FT_I2P_PORT) || 0,
  transit: process.env.FT_TRANSIT === "true",
  noticePort: Number(process.env.FT_NOTICE_PORT) || 8080,
  abuseContact: process.env.FT_ABUSE || "",
};
fs.writeFileSync(process.env.FT_NODE_PLIST, renderNodePlist(cfg), "utf8");
if (cfg.guiEnabled) {
  fs.writeFileSync(process.env.FT_GUI_PLIST, renderGuiPlist(cfg), "utf8");
}
if (cfg.exitMode === "private" || cfg.exitMode === "public") {
  fs.writeFileSync(
    process.env.FT_PF_PLIST,
    renderPfBootPlist({
      installDir: cfg.installDir,
      mode: cfg.exitMode,
      i2pPort: cfg.i2pPort,
      noticePort: cfg.noticePort,
      allowSsh: process.env.FT_ALLOW_SSH === "yes",
    }),
    "utf8",
  );
}
'

echo "Generated node plist: ${NODE_PLIST}"
if [ "$GUI_BOOL" = "true" ]; then
  echo "Generated GUI plist:  ${GUI_PLIST}"
else
  echo "GUI disabled (headless mode): no GUI LaunchAgent installed."
fi
if [ "$EXIT_MODE" = "private" ] || [ "$EXIT_MODE" = "public" ]; then
  echo "Generated pf plist:   ${PF_PLIST}"
fi

if [ "$DRY_RUN" = "1" ]; then
  if [ "$WITH_VM" = "1" ]; then
    echo "DRY_RUN (with-vm): would install vfkit qemu openvpn wireguard-tools gnupg via Homebrew for LUKS2 Debian ${DEBIAN_RELEASE} VM."
  fi
  echo "DRY_RUN complete (mode=${MODE}, gui=${GUI_BOOL}, network=${NETWORK}, exit=${EXIT_MODE}, with_vm=${WITH_VM})."
  exit 0
fi

if [ "$WITH_VM" = "1" ] && command -v brew >/dev/null 2>&1; then
  echo "Installing open-source vfkit, QEMU (HVF), OpenVPN & WireGuard for encrypted Debian VM (${DEBIAN_RELEASE})..."
  brew install vfkit qemu openvpn wireguard-tools gnupg || true
fi

# 6. Create unprivileged user (Mac Server), data & log dirs, install CLI, build .app, and bootstrap launchd
if [ "$MODE" = "server" ]; then
  ensure_mac_service_user
  sudo mkdir -p "$DATA_DIR" "$LOG_DIR"
  sudo chown -R "${SERVICE_USER}:${SERVICE_USER}" "$DATA_DIR" "$LOG_DIR"
  sudo chmod 700 "$DATA_DIR"
  sudo ln -sf "${INSTALL_DIR}/bin/ft-node-mac" /usr/local/bin/ft-node-mac
  sudo launchctl bootout system "$NODE_PLIST" 2>/dev/null || true
  sudo launchctl bootstrap system "$NODE_PLIST"
  if [ "$GUI_BOOL" = "true" ]; then
    sudo launchctl bootout system "$GUI_PLIST" 2>/dev/null || true
    sudo launchctl bootstrap system "$GUI_PLIST"
  fi
else
  mkdir -p "$DATA_DIR" "$LOG_DIR"
  chmod 700 "$DATA_DIR"
  BIN_TARGET="/usr/local/bin"
  [ -d /opt/homebrew/bin ] && [ -w /opt/homebrew/bin ] && BIN_TARGET="/opt/homebrew/bin"
  ln -sf "${INSTALL_DIR}/bin/ft-node-mac" "${BIN_TARGET}/ft-node-mac" 2>/dev/null || true
  UID_NUM="$(id -u)"
  launchctl bootout "gui/${UID_NUM}" "$NODE_PLIST" 2>/dev/null || true
  launchctl bootstrap "gui/${UID_NUM}" "$NODE_PLIST"
  if [ "$GUI_BOOL" = "true" ]; then
    launchctl bootout "gui/${UID_NUM}" "$GUI_PLIST" 2>/dev/null || true
    launchctl bootstrap "gui/${UID_NUM}" "$GUI_PLIST"
    TOMATO_GUI_PORT="$GUI_PORT" sh "${INSTALL_DIR}/mac/build-app.sh" "/Applications/Flying Tomato Node.app"
  fi
fi

if [ "$EXIT_MODE" = "private" ] || [ "$EXIT_MODE" = "public" ]; then
  if [ -z "$APPLY_FIREWALL" ] && [ -t 0 ]; then
    printf "Apply macOS silent pf firewall & IPv6 egress rotation now? [y/N]: "
    read -r APPLY_FIREWALL || APPLY_FIREWALL=""
  fi
  if [ "$MODE" = "server" ] && [ -z "$ALLOW_SSH" ] && [ -t 0 ]; then
    printf "Keep SSH (port 22) open in macOS pf firewall so you stay connected to this Mac Server? [Y/n]: "
    read -r SSH_ANS || SSH_ANS="y"
    case "$SSH_ANS" in n|N|no|NO) ALLOW_SSH="no" ;; *) ALLOW_SSH="yes" ;; esac
  fi
  case "$APPLY_FIREWALL" in
    y|Y|yes|YES)
      SSH_FLAG=""
      [ "$ALLOW_SSH" = "yes" ] && SSH_FLAG="--allow-ssh"
      # shellcheck disable=SC2086
      sudo sh "${INSTALL_DIR}/mac/ft-exit-mac.sh" --apply --mode "$EXIT_MODE" --i2p-port "$I2P_PORT" --notice-port "$NOTICE_PORT" $SSH_FLAG
      if [ -f "$PF_PLIST" ]; then
        sudo cp "$PF_PLIST" /Library/LaunchDaemons/com.flyingtomato.pf.plist 2>/dev/null || true
        sudo launchctl bootout system /Library/LaunchDaemons/com.flyingtomato.pf.plist 2>/dev/null || true
        sudo launchctl bootstrap system /Library/LaunchDaemons/com.flyingtomato.pf.plist 2>/dev/null || true
      fi
      ;;
  esac
fi

echo ""
echo "Flying Tomato macOS Full Node (${NETWORK}, ${MODE}) is running."
if [ "$GUI_BOOL" = "true" ]; then
  echo "  Control Center GUI: http://127.0.0.1:${GUI_PORT}/  (or open '/Applications/Flying Tomato Node.app')"
  echo "  Disable GUI anytime: ft-node-mac gui-disable"
else
  echo "  Headless mode: GUI is disabled. Enable anytime with: ft-node-mac gui-enable"
fi
echo "  Check status: ft-node-mac status"
