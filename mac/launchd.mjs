/**
 * macOS platform utilities, LaunchAgent / LaunchDaemon XML plist generators,
 * and BSD Packet Filter (pf) silent host-profile renderers for Flying Tomato Full Node.
 */
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

export const MAC_SERVER_USER = "_flyingtomato";

export function xmlEscape(value) {
  return String(value ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");
}

/** Resolves default macOS Application Support data directory for desktop vs Mac Server. */
export function macDataDir({ mode = "desktop", network = "live", homeDir = os.homedir() } = {}) {
  const net = String(network).toLowerCase() === "testnet" ? "testnet" : "live";
  if (mode === "server") return `/Library/Application Support/FlyingTomato/${net}`;
  return path.join(homeDir, "Library", "Application Support", "FlyingTomato", net);
}

/** Resolves default macOS log directory for desktop LaunchAgent vs server LaunchDaemon. */
export function macLogDir({ mode = "desktop", network = "live", homeDir = os.homedir() } = {}) {
  const net = String(network).toLowerCase() === "testnet" ? "testnet" : "live";
  if (mode === "server") return `/Library/Logs/FlyingTomato/${net}`;
  return path.join(homeDir, "Library", "Logs", "FlyingTomato", net);
}

/** Locates Node.js binary across env override, Homebrew keg-only node@22, standard Homebrew, or PATH. */
export function findNodeBinary(env = process.env) {
  const candidates = [
    env.TOMATO_NODE_BIN,
    "/opt/homebrew/opt/node@22/bin/node",
    "/opt/homebrew/bin/node",
    "/usr/local/opt/node@22/bin/node",
    "/usr/local/bin/node",
  ].filter(Boolean);
  for (const candidate of candidates) {
    try {
      if (fs.existsSync(candidate)) return candidate;
    } catch {
      // continue
    }
  }
  return "node";
}

/** Locates i2pd binary across env override, Apple Silicon Homebrew, Intel Homebrew, or PATH. */
export function findI2pdBinary(env = process.env) {
  const candidates = [
    env.TOMATO_I2PD_BIN,
    "/opt/homebrew/bin/i2pd",
    "/usr/local/bin/i2pd",
    "/opt/local/bin/i2pd",
  ].filter(Boolean);
  for (const candidate of candidates) {
    try {
      if (fs.existsSync(candidate)) return candidate;
    } catch {
      // continue
    }
  }
  return "i2pd";
}

/**
 * Renders the macOS launchd XML plist for the core Flying Tomato Full Node daemon.
 * In `server` mode, runs as the dedicated unprivileged `_flyingtomato` macOS service account
 * (never as root) unless overridden.
 */
export function renderNodePlist({
  mode = "desktop",
  network = "live",
  installDir = "/opt/flying-tomato-node",
  dataDir = "",
  logDir = "",
  nodeBin = "/opt/homebrew/bin/node",
  i2pdBin = "/opt/homebrew/bin/i2pd",
  guiEnabled = mode === "desktop",
  guiPort = 8788,
  exitMode = "none",
  families = "v4",
  i2pPort = 0,
  transit = false,
  noticePort = 8080,
  abuseContact = "",
  rlnRoot = "",
  userName = mode === "server" ? MAC_SERVER_USER : "",
  groupName = mode === "server" ? MAC_SERVER_USER : "",
} = {}) {
  const net = String(network).toLowerCase() === "testnet" ? "testnet" : "live";
  const label = `com.flyingtomato.node.${net}`;
  const data = dataDir || macDataDir({ mode, network: net });
  const logs = logDir || macLogDir({ mode, network: net });

  const envVars = {
    PATH: "/opt/homebrew/opt/node@22/bin:/opt/homebrew/bin:/usr/local/opt/node@22/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin",
    TOMATO_NETWORK: net,
    TOMATO_DATA: data,
    TOMATO_CONF_DIR: installDir,
    TOMATO_I2PD_BIN: i2pdBin,
    TOMATO_GUI: guiEnabled ? "1" : "0",
    TOMATO_GUI_PORT: String(guiPort),
    TOMATO_EXIT_MODE: String(exitMode || "none"),
    TOMATO_EXIT_FAMILIES: String(families || "v4"),
    TOMATO_I2P_PORT: String(Number(i2pPort) || 0),
    TOMATO_I2P_TRANSIT: transit ? "true" : "false",
    TOMATO_NOTICE_PORT: String(Number(noticePort) || 8080),
    ...(abuseContact ? { TOMATO_ABUSE_CONTACT: String(abuseContact) } : {}),
    ...(rlnRoot ? { TOMATO_RLN_ROOT: String(rlnRoot) } : {}),
  };

  const envXml = Object.entries(envVars)
    .map(([k, v]) => `    <key>${xmlEscape(k)}</key>\n    <string>${xmlEscape(v)}</string>`)
    .join("\n");

  const userXml =
    mode === "server" && userName
      ? `  <key>UserName</key>\n  <string>${xmlEscape(userName)}</string>\n${
          groupName ? `  <key>GroupName</key>\n  <string>${xmlEscape(groupName)}</string>\n` : ""
        }`
      : "";

  return `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${xmlEscape(label)}</string>
  <key>ProgramArguments</key>
  <array>
    <string>${xmlEscape(nodeBin)}</string>
    <string>${xmlEscape(path.join(installDir, "server.mjs"))}</string>
  </array>
  <key>WorkingDirectory</key>
  <string>${xmlEscape(installDir)}</string>
${userXml}  <key>EnvironmentVariables</key>
  <dict>
${envXml}
  </dict>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>ProcessType</key>
  <string>Background</string>
  <key>StandardOutPath</key>
  <string>${xmlEscape(path.join(logs, "node.out.log"))}</string>
  <key>StandardErrorPath</key>
  <string>${xmlEscape(path.join(logs, "node.err.log"))}</string>
</dict>
</plist>
`;
}

/**
 * Renders the optional macOS Desktop GUI LaunchAgent / LaunchDaemon plist (`127.0.0.1` only).
 * Kept separate from the node daemon so Desktop or Mac Server operators can disable/enable
 * the GUI at any time without stopping the full node.
 */
export function renderGuiPlist({
  mode = "desktop",
  network = "live",
  installDir = "/opt/flying-tomato-node",
  dataDir = "",
  logDir = "",
  nodeBin = "/opt/homebrew/bin/node",
  guiPort = 8788,
  userName = mode === "server" ? MAC_SERVER_USER : "",
  groupName = mode === "server" ? MAC_SERVER_USER : "",
} = {}) {
  const net = String(network).toLowerCase() === "testnet" ? "testnet" : "live";
  const label = `com.flyingtomato.gui.${net}`;
  const data = dataDir || macDataDir({ mode, network: net });
  const logs = logDir || macLogDir({ mode, network: net });
  const userXml =
    mode === "server" && userName
      ? `  <key>UserName</key>\n  <string>${xmlEscape(userName)}</string>\n${
          groupName ? `  <key>GroupName</key>\n  <string>${xmlEscape(groupName)}</string>\n` : ""
        }`
      : "";

  return `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${xmlEscape(label)}</string>
  <key>ProgramArguments</key>
  <array>
    <string>${xmlEscape(nodeBin)}</string>
    <string>${xmlEscape(path.join(installDir, "gui", "gui-server.mjs"))}</string>
  </array>
  <key>WorkingDirectory</key>
  <string>${xmlEscape(installDir)}</string>
${userXml}  <key>EnvironmentVariables</key>
  <dict>
    <key>PATH</key>
    <string>/opt/homebrew/opt/node@22/bin:/opt/homebrew/bin:/usr/local/opt/node@22/bin:/usr/local/bin:/usr/bin:/bin</string>
    <key>TOMATO_NETWORK</key>
    <string>${xmlEscape(net)}</string>
    <key>TOMATO_DATA</key>
    <string>${xmlEscape(data)}</string>
    <key>TOMATO_GUI</key>
    <string>1</string>
    <key>TOMATO_GUI_PORT</key>
    <string>${xmlEscape(String(guiPort))}</string>
    <key>TOMATO_NODE_URL</key>
    <string>http://127.0.0.1:8787</string>
  </dict>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>${xmlEscape(path.join(logs, "gui.out.log"))}</string>
  <key>StandardErrorPath</key>
  <string>${xmlEscape(path.join(logs, "gui.err.log"))}</string>
</dict>
</plist>
`;
}

/**
 * Renders the macOS boot-time `pf` firewall LaunchDaemon plist so silent exit rules survive
 * macOS reboots and system software updates.
 */
export function renderPfBootPlist({
  installDir = "/opt/flying-tomato-node",
  mode = "private",
  i2pPort = 0,
  noticePort = 8080,
  allowSsh = false,
} = {}) {
  const args = [
    "/bin/sh",
    path.join(installDir, "mac", "ft-exit-mac.sh"),
    "--apply",
    "--mode",
    mode === "public" ? "public" : "private",
    "--i2p-port",
    String(Number(i2pPort) || 0),
    "--notice-port",
    String(Number(noticePort) || 8080),
    ...(allowSsh ? ["--allow-ssh"] : []),
  ];
  const argsXml = args.map((a) => `    <string>${xmlEscape(a)}</string>`).join("\n");
  return `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.flyingtomato.pf</string>
  <key>ProgramArguments</key>
  <array>
${argsXml}
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <false/>
</dict>
</plist>
`;
}

/**
 * Renders the macOS BSD `pf` Packet Filter filter-anchor ruleset (`/etc/pf.anchors/com.flyingtomato.exit`)
 * enforcing §11.6 + Decision 2 on macOS (100% valid anchor syntax for `pfctl -nf` — uses `pass quick on lo0 all`
 * rather than main-file-only `set skip on lo0`):
 *   - Private exit: completely silent (drop all unsolicited inbound + ICMP echo).
 *   - Public exit: silent EXCEPT fixed I2P transport port (NTCP2 TCP + SSU2 UDP) and port 80 exit notice.
 *   - Optional `allowSsh`: keeps port 22 open for headless Mac Server remote administration.
 */
export function renderMacPfRules({ mode = "private", i2pPort = 0, allowSsh = false } = {}) {
  const port = Math.floor(Number(i2pPort) || 0);
  if (mode === "public" && (port < 1024 || port > 65535)) {
    throw new Error("Public exits require a fixed reachable I2P transport port (1024–65535).");
  }
  const rules = [
    "# Flying Tomato macOS Silent Exit Filter Anchor (com.flyingtomato.exit)",
    "pass quick on lo0 all",
    "block drop in all",
    "pass out all keep state",
    "pass in inet6 proto ipv6-icmp icmp6-type { neighbrsol, neighbradv, routeradv, unreach, toobig, timex, paramprob } keep state",
  ];
  if (allowSsh) {
    rules.push("pass in proto tcp to port 22 keep state      # Optional Mac Server SSH admin");
  }
  if (mode === "public") {
    rules.push(`pass in proto tcp to port ${port} keep state  # I2P NTCP2`);
    rules.push(`pass in proto udp to port ${port} keep state  # I2P SSU2`);
    rules.push("pass in proto tcp to port 80 keep state      # Public exit notice (§11.7)");
  } else if (port >= 1024 && port <= 65535) {
    rules.push(`pass in proto tcp to port ${port} keep state  # Optional private I2P NTCP2`);
    rules.push(`pass in proto udp to port ${port} keep state  # Optional private I2P SSU2`);
  }
  return `${rules.join("\n")}\n`;
}

/**
 * Renders the macOS BSD `pf` NAT/translation anchor (`/etc/pf.anchors/com.flyingtomato.exit.nat`)
 * redirecting external port 80 traffic to the unprivileged local notice server (default 127.0.0.1:8080)
 * so native macOS public exits serve port 80 without running Node as root.
 */
export function renderMacPfRdrRules({ noticePort = 8080 } = {}) {
  const target = Math.floor(Number(noticePort) || 8080);
  if (target < 1024 || target > 65535) throw new Error("Notice target port must be 1024–65535.");
  return [
    "# Flying Tomato macOS Public Exit Port-80 Redirect Anchor (com.flyingtomato.exit.nat)",
    `rdr pass inet proto tcp from any to any port 80 -> 127.0.0.1 port ${target}`,
    `rdr pass inet6 proto tcp from any to any port 80 -> ::1 port ${target}`,
    "",
  ].join("\n");
}
