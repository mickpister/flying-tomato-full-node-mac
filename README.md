<p align="center">
  <img src="logo.png" alt="Flying Tomato" width="280">
</p>

# Flying Tomato Full Node for macOS (`v0.01`) — Purely Native Desktop App & Headless Mac Server

Version **0.01** (wire protocol version **0.01**). The **purely native macOS** edition (Apple Silicon `arm64` & Intel `x86_64`) derived directly from the hardened `v0.01` **[flying-tomato-full-node](https://github.com/mickpister/flying-tomato-full-node)** root, paired with **[flying-tomato-android](https://github.com/mickpister/flying-tomato-android)**.

All Linux container and Docker artifacts have been stripped. This distribution runs **100% natively on macOS** using Homebrew `node@22`, native `i2pd`, `launchd` (`LaunchAgent` / `LaunchDaemon`), macOS BSD `pf` silent firewall, and a compiled Swift/WebKit + Security.framework `.app` bundle with **full cryptographically integrated GUI parity across all 9 workspaces** (zero plaintext overlay).

| Profile | Service Manager | Data Location | Encrypted Native GUI (`127.0.0.1:8788`) |
|---|---|---|---|
| **Mac Desktop (Integrated GUI)** | User `LaunchAgent` (`~/Library/LaunchAgents`) | `~/Library/Application Support/FlyingTomato/<live\|testnet>` | **Enabled** + `/Applications/Flying Tomato Node.app` (Swift WKWebView + Keychain + X25519/AES-256-GCM IPC) |
| **Mac Desktop (Headless)** | User `LaunchAgent` (`--no-gui`) | `~/Library/Application Support/FlyingTomato/<live\|testnet>` | **Disabled** (`TOMATO_GUI=0`) |
| **Mac Server (Headless)** | System `LaunchDaemon` (`/Library/LaunchDaemons`, `_flyingtomato`) | `/Library/Application Support/FlyingTomato/<live\|testnet>` | **Disabled by default** (toggle anytime via `ft-node-mac gui-enable` / `gui-disable`) |

---

## What's All This Flying Tomato Business?

Ever wonder why a winged pirate tomato is hurtling straight at the surveillance Internet?

Because the modern web still forces you to trade your IP address, your DNS history, your phone metadata, and your wallet activity to centralized gatekeepers—and even legacy anonymity tools like Tor still wrestle with centralized directory authorities, single-circuit traffic correlation, plaintext local overlays, and harvest-now-decrypt-later quantum eavesdropping.

**Flying Tomato (`v0.01`)** is a rebellious, post-quantum peer-to-peer network engineered from scratch to replace that fragile stack with one cohesive, zero-IP ecosystem—where a single **24-word recovery phrase** deterministically unlocks everything you need to communicate, browse, transact, and self-host without ever leaking your network location:

- **Sovereign `.tomato` DINS Naming (Zero ICANN, Zero IP):** The **Decentralized Identity Naming System (DINS)** maps human-readable addresses like `crazymonkey.tomato` or `dins://rebel.tomato` through blinded `scrypt` tokens and a Genesis-anchored Merkle-DAG (`05/Dec/2026` *Times* Genesis Leaf-0) with dual `Ed25519 + NIST FIPS 205 SLH-DSA-SHA2-128f` proofs. Sites default to **Private** (exact-address only) or opt in to **Public Searchable** discovery via embedded ZK-Gopher search.
- **Mandatory-Garlic VoDINS Calls & Messaging:** Real-time **Voice over DINS (`ft-vodins-pq-v1`)** and messaging run *always* over zero-knowledge garlic routing with hybrid `X25519 + ML-KEM-768` (FIPS 203) ratchets and constant-rate 160-byte cover padding—no clearnet fallback, no WebRTC IP leaks.
- **Self-Healing Garlic Data Swarms:** Files, mailboxes, and `.tomato` web pages are striped into blinded 512-byte **Reed-Solomon `RS(4,2)`** shards across a three-tier weighted fair queuing mesh (`0x1098` passive / `0xe9dc` active / `0xeadd` miner).
- **Post-Quantum DeFi & Blockchain Bridge:** Two-layer **`X25519MLKEM768`** (`0x11EC`) DINS-to-IP tunneling lets your local wallet fetch Chainlink/Uniswap v3 quotes and broadcast locally signed Ethereum, Bitcoin, and Solana transactions without your IP ever touching an RPC node—and without any relay ever seeing your keys.
- **Encrypted Debian Containers & Fail-Closed 15-VPN Exit Mesh:** Spin up two-level seed-derived **LUKS2** isolated Debian virtual machines to host live `.tomato` blogs or services, and browse clearnet or Debian APT mirrors strictly through a fail-closed **Private or Public Community VPN Exit Relay** (supporting 15 API-enabled VPN providers).

Curious? Pick a browser to explore `.tomato` sites in minutes, run a full node on Linux, macOS, or Windows to strengthen the mesh, install the serverless-resilient Android client, or dive into the **39-page Technical White Paper** by **Hastiin Hóyą́**.

### Explore the Flying Tomato `v0.01` Ecosystem

| Distribution | Platform / Role | Repository |
| :--- | :--- | :--- |
| **Linux Full Node** | Canonical Root — Full Node, Encrypted 14-Workspace GUI & `--headless` Server | [`mickpister/flying-tomato-full-node`](https://github.com/mickpister/flying-tomato-full-node) |
| **macOS Full Node** | Purely Native Apple Silicon/Intel Full Node, Swift `WKWebView` GUI & Headless Server | [`mickpister/flying-tomato-full-node-mac`](https://github.com/mickpister/flying-tomato-full-node-mac) |
| **Windows Full Node** | Purely Native Windows Full Node, Edge WebView2 + DPAPI GUI & Headless Server | [`mickpister/flying-tomato-full-node-windows`](https://github.com/mickpister/flying-tomato-full-node-windows) |
| **Android Handset** | Serverless-Resilient P2P Messenger, VoDINS Phone, Data Swarm & Web3 Wallet | [`mickpister/flying-tomato-android`](https://github.com/mickpister/flying-tomato-android) |
| **Linux Browser** | Dual-Mode `.tomato` DINS, ZK-Gopher Search & Fail-Closed Exit-Relay Browser (Debian/Ubuntu) | [`mickpister/flying-tomato-linux-browser`](https://github.com/mickpister/flying-tomato-linux-browser) |
| **Windows Browser** | Native Edge WebView2 + DPAPI `.tomato` DINS & Fail-Closed Exit-Relay Browser | [`mickpister/flying-tomato-windows-browser`](https://github.com/mickpister/flying-tomato-windows-browser) |
| **macOS Browser** | Native Cocoa `WKWebView` + Keychain `.tomato` DINS & Fail-Closed Exit-Relay Browser | [`mickpister/flying-tomato-mac-browser`](https://github.com/mickpister/flying-tomato-mac-browser) |
| **Bitcoin Full Node** | Standalone Post-Quantum Bitcoin Core (`2mato1z...` / Dual-Mode P2TR+Annex) with Embedded C++20 Flying Tomato Full Node | [`mickpister/bitcoin-flying-tomato`](https://github.com/mickpister/bitcoin-flying-tomato) |
| **Technical White Paper** | 39-Page Architecture Specification & Formal Proofs by **Hastiin Hóyą́** (9 TikZ Diagrams) | [`whitepaper/flying-tomato-whitepaper.pdf`](./whitepaper/flying-tomato-whitepaper.pdf) |

---

## Quick Start on macOS

```sh
git clone https://github.com/mickpister/flying-tomato-full-node-mac.git
cd flying-tomato-full-node-mac
./install-mac.sh
```

`install-mac.sh` installs Homebrew dependencies (`node@22`, `i2pd`), lets you select **Desktop (Integrated GUI) / Desktop (Headless) / Mac Server**, **Mainnet (`live`/`mainnet`) vs. Testnet (`testnet`)**, and **Exit Relay Mode** (`none` zero-port default, `private`, or `public`), renders isolated `launchd` plists, installs the `ft-node-mac` CLI, and compiles + ad-hoc signs `/Applications/Flying Tomato Node.app` with `-framework Cocoa -framework WebKit -framework Security`.

### Non-Interactive Examples (Mainnet & Testnet Parity)

```sh
# 1. Mac Desktop with Integrated Encrypted GUI on Mainnet (live)
./install-mac.sh --mode desktop --gui yes --network mainnet --exit none

# 2. Mac Desktop headless (GUI completely disabled) on Testnet
./install-mac.sh --mode desktop --no-gui --network testnet --exit none

# 3. Mac Server headless LaunchDaemon (unprivileged _flyingtomato) on Mainnet
sudo ./install-mac.sh --mode server --no-gui --network live --exit none

# 4. Mac Server with opt-in Public Exit + macOS BSD pf silent firewall + IPv6 PMTUD
sudo ./install-mac.sh --mode server --no-gui --network live --exit public \
  --families v4,v6 --i2p-port 14567 --transit false --abuse abuse@example.org --apply-firewall yes
```

### Managing the macOS Node (`ft-node-mac`)

```sh
ft-node-mac status             # Health, network mode (live/testnet), version 0.01, and GUI status
ft-node-mac gui-disable        # Disable GUI completely while the full node keeps running headless
ft-node-mac gui-enable         # Re-enable the encrypted Control Center (127.0.0.1:8788)
ft-node-mac gui-open           # Open /Applications/Flying Tomato Node.app
ft-node-mac dest               # Print this Mac's persistent I2P garlic destination
ft-node-mac token              # Print the local admin token (never exposed to browser DOM)
ft-node-mac enroll <handle>    # Issue a signed fee-exempt seed certificate for <handle>
ft-node-mac owner <edPub>      # Register an RSAC owner public key
ft-node-mac export [file.ftx]  # Seal an encrypted portable .ftx backup of the data directory
ft-node-mac firewall-verify --mode public --i2p-port 14567
./uninstall-mac.sh             # Unload launchd services & remove app (add --purge-data to wipe data)
```

---

## Integrated Encrypted macOS GUI Architecture (Zero Plaintext Overlay)

Unlike an insecure browser wrapper that passes plaintext secrets across an unauthenticated localhost HTTP overlay, the macOS GUI (`mac/FlyingTomatoApp.swift`, `gui/gui-server.mjs`, `gui/crypto-engine.mjs`, `gui/ipc-crypto.js`, `gui/app.js`) is **fully integrated with every cryptographic primitive**:

1. **In-Process Cryptographic Engine (`gui/crypto-engine.mjs`):**
   - Private keys, the 24-word recovery phrase, deterministic **Ed25519 / X25519 / RSAC / EVM (EIP-55) / Solana (Base58) / BTC (Bech32) / 10-digit phone** keys, `secp256k1` `zkroll` proofs, E2EE message encryption, Circle epoch keys, client-side AES-256-GCM + RS(4,2) swarm striping, `ftpk-pgp-v1` keyserver sealing, Leaf-0 Merkle verification, and single-use RSAC capability signing (`lines.capability`) all execute **in-process** inside the sealed vault (`mac-vault.json`, `0600`, AES-256-GCM + `scrypt` N=2^15).
   - Locking the vault (`vault.lock` or menu bar **Lock Vault**) zeroes active secret key buffers (`fill(0)`) in memory immediately.
2. **End-to-End Encrypted Local IPC (`gui/gui-server.mjs` + `gui/ipc-crypto.js`):**
   - Zero unauthenticated API endpoints: BOTH `GET /api/handshake` and `POST /api/rpc` require a per-launch 256-bit `X-FT-Session` bearer token written `0600` to `<dataDir>/gui-session.json` and deleted on shutdown.
   - Every RPC request and response travels encrypted over `/api/rpc` using ephemeral **X25519 + HKDF-SHA256 + AES-256-GCM** (`ft-mac-ipc-req-v1` / `ft-mac-ipc-res-v1`) with strictly monotonic sequence numbers (`seq`) preventing replay (`409`).
   - Strict loopback `Host` (`127.0.0.1` / `localhost`) and `Origin` validation blocks DNS-rebinding and cross-origin attacks (`403`).
   - Strict Content-Security-Policy (`default-src 'self'; script-src 'self'; style-src 'self'; frame-ancestors 'none'`) with **zero `'unsafe-inline'`** and zero unsafe `.innerHTML` rendering.
   - `admin.token` is never exposed to the UI layer or IPC wire.
3. **Hardened Native Swift Shell (`mac/FlyingTomatoApp.swift`):**
   - Uses `WKWebsiteDataStore.nonPersistent()` so WebKit writes zero decrypted vault/chat caches to disk.
   - Enforces a strict `WKNavigationDelegate` that cancels every external, clearnet, or `file://` URL — allowing ONLY `http://127.0.0.1:<guiPort>`.
   - Reads `0600` `gui-session.json` natively and injects `window.__FT_NATIVE_SESSION__` via `WKUserScript` at document start.
   - Bridges **macOS Keychain Services** (`SecItemAdd`/`SecItemCopyMatching`/`SecItemDelete` with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) via `WKScriptMessageHandler` (`ftNative`).

### Full 9-Workspace Android Feature Parity on macOS

1. **Vault & Identity:** Create/restore 24-word recovery phrase, deterministic keys, lock/zeroize, macOS Keychain unlock, `.ftx` unlock code derivation.
2. **Chats & Circles (E2EE):** Ephemeral X25519 + HKDF-SHA256 + AES-256-GCM 1:1 messaging and forward-secret epoch-rotated group Circles.
3. **Voice & Relay:** Encrypted Opus voice frame self-test & bounded I2P mailbox relay controls.
4. **People, Keyring & `.tomato` Decentralized Identity Naming System (DINS):** Real `secp256k1` `zkroll` blinded discovery (`put` / `find` / `roster` / `beat` / `drop`), mutual Ed25519 keyring certification, and opaque `ftpk-pgp-v1` keyserver publishing & Leaf-0 `05/Dec/2026` Merkle verification.
5. **Multi-Chain Web3 Wallet:** Deterministic EVM (EIP-55 `0x...`), Solana (Base58), and Bitcoin (Bech32 `bc1q...`) accounts with in-process message signing and encrypted backup export.
6. **Swarm Files & Private Mirror:** Client-side AES-256-GCM + 512 B Reed-Solomon RS(4,2) upload/recovery and private encrypted local Merkle mirror.
7. **DINS Sites & Route Lab:** Publish/read signed `dins://` sites and verify multi-hop garlic encryption & peel paths.
8. **Full Node & RSAC:** Live health, `05/Dec/2026` Genesis Anchor, Leaf-0 Merkle root, RSAC owner registration, dispositions (`0x1098`/`0xe9dc`/`0x2692`), DINS subnets/ports, peer federation sync, storage quota, handle enrollment, and `.ftx` migration.
9. **Opt-In Exit & BSD `pf`:** Silent Private Exit, Public Exit (with mandatory typed confirmation phrase and reachability gates), exit policy, and macOS BSD `pf` firewall inspection.

---

## Core Cryptographic & Architectural Hardening (`v0.01`)

Identical across **Mainnet (`live`/`mainnet`)** and **Testnet (`testnet`)**, and byte-identical to the Linux `v0.01` root core:

- **Strict Ed25519 & X25519 Validation (`protocol.mjs`, `contract.mjs`, `nodeid.mjs`, `fednet.mjs`, `dins-cert.mjs`, `distributed.mjs`, `portd.mjs`, `server.mjs`, `gui/crypto-engine.mjs`):** Non-canonical/malleable Ed25519 signatures rejected (`{ zip215: false }`), all-zero X25519 shared secrets rejected, and zero-key/invalid-point inputs caught cleanly.
- **Genesis `05/Dec/2026` Timestamp Escalation & First-Come-First-Served Ledger (`dins-cert.mjs`, `fednet.mjs`):**
  ```text
  STATEMENT           = "The Times 05/Dec/2026 Q-Day: are AI and quantum computing about to break the internet?"
  H1                  = SHA-512(PCH_HEADER_BYTES)
                      = e5003c3a32c9a260654053e5e802063d9483deaf180ea55569f9cddcbdef0842
                        ac7be9d4ec85a4f88a3b3f7d9369e9289ddc82d115ff6789830cb3b781bd0945
  GENESIS_ANCHOR      = SHA-512(SHA-512(H1 || UTF8(STATEMENT)))
                      = 6d8d8c4e02d96f809f3c7f4063ef736135c97ce3907e02203f59667efe43b753
                        957ac8921ccd0397bbf8a9f40ed3435419bb244dac10b6c8f8a3fb79b58b1b16
  MERKLE_GENESIS_ROOT = SHA-256(GENESIS_ANCHOR)
                      = 4c0d1f4e50228ec5f67fa2dab0b4c1b54ee8968c04de2f86c88a8586a470b62e
  ```
  - Every DAG entry is committed into a cached RFC-6962 domain-separated SHA-256 binary Merkle tree with **Leaf 0 permanently pinned to `MERKLE_GENESIS_ROOT`**.
  - Peer-floored first-seen timestamps prevent rogue backdating nodes from hijacking existing `.tomato` DINS or discovery claims (`409`).
  - Strict parent-causal ordering, monotonic epoch escalation, bounded `stampOk()` epoch checks, and verified `dins-cert` DAG admission.
- **Zero-Knowledge Proofs & Blinded Privacy (`zk.mjs`, `contract.mjs`, `server.mjs`):** Verify-only `secp256k1` `zkroll` Schnorr verifier; `find` never returns private/unlisted records on unblinded `edPub` lookup; `discover-beat` / `discover-drop` enforce monotonic timestamps and replay defense; `ks-put` v1 strips unsigned fields.
- **512-Byte Reed-Solomon (4+2) Swarm & Bounded Traffic Security (`swarm.mjs`, `mirror.mjs`, `portable.mjs`, `relay.mjs`):** Authenticated SHA-256 piece recovery from any 4 of 6 shards, bounded ingest buckets with TTL eviction, garlic forwarding restricted exclusively to I2P destinations (`.b32.i2p` / I2P dest, zero clearnet IPs), atomic local Merkle mirror with orphan GC, and AES-256-GCM `.ftx` staging-verified import.
- **Distributed Primitives & macOS BSD `pf` (`distributed.mjs`, `portd.mjs`, `runtime.mjs`, `mac/launchd.mjs`, `mac/ft-exit-mac.sh`):**
  - 5-of-7 threshold BLS12-381 round beacons with TOFU group-key pinning and rollback rejection.
  - Worker-thread timeout-enforced deterministic WASM compute (`compute-pull`, owner-authenticated).
  - Native macOS `verifyLiveHostProfile()` checks BSD `pfctl` anchors (`com.flyingtomato`, `com.flyingtomato.rdr`) and Darwin `sysctl` (`net.inet.icmp.bmcastecho=0`, `net.inet6.ip6.use_tempaddr=1`) plus IPv6 PMTUD `icmp6-type { unreach, toobig, timex, paramprob }`.

---

## Repository Layout (Purely Native macOS `v0.01`)

```text
server.mjs               HTTP-over-I2P route handler (all 26 frozen routes + native macOS i2pd/launchd wiring)
runtime.mjs              Mainnet/Testnet isolation, dynamic i2pd.conf, I2PControl polling, Darwin pfctl/sysctl verifier
fednet.mjs               Federated Merkle DAG, 7-day rotating epochs, Leaf-0 SHA-256 Merkle tree, peer-floored conflicts
dins-cert.mjs            PCH .to ma to schema, 05/Dec/2026 Genesis Anchor, Merkle tree & FTPK key blocks
nodeid.mjs               Node genesis, epoch chains, node bulbs, path verification & keyserver primitives
contract.mjs             Shared limits, blinded scrypt tokens, signed lines, mailbox PoW & RSAC scopes
protocol.mjs             Frozen route list (26 routes, VERSION = "0.01")
swarm.mjs                512-byte RS(4,2) cells, parity striping, SHA-256 recovery & bounded ingest
zk.mjs                   Verify-only secp256k1 zkroll Schnorr verifier (141 B commitment / 65 B proof)
names.mjs                Legacy v1 single-label blinded DINS registry
mirror.mjs               Atomic private local Merkle backup tree with orphan block garbage collection
portable.mjs             AES-256-GCM encrypted .ftx container export/import
relay.mjs                Bounded voice call relay with per-probe timeout and concurrency caps
distributed.mjs          Threshold BLS12-381 beacons, deterministic WASM compute, storage proofs, exit scheduling
portd.mjs                DINS subnet tree, port tunnel lifecycle, private/public exit controller
gui/crypto-engine.mjs    In-process AES-256-GCM Vault, Wallet, E2EE Chats/Circles, zkroll, Swarm, DINS & RSAC signer
gui/gui-server.mjs       Authenticated X25519 + HKDF-SHA256 + AES-256-GCM local IPC server (0600 session token)
gui/ipc-crypto.js        Pure-JS RFC-7748 X25519 + WebCrypto HKDF-SHA256 + AES-256-GCM browser/WKWebView client
gui/index.html           Strict-CSP 9-workspace UI (zero inline scripts/styles)
gui/styles.css           Native dark macOS Control Center theme
gui/app.js               Encrypted IPC UI controller (zero unsafe .innerHTML)
mac/FlyingTomatoApp.swift  Native Swift Menu Bar + hardened WKWebView + macOS Keychain Services bridge
mac/launchd.mjs          macOS LaunchAgent/LaunchDaemon plist & BSD pf/rdr rule generator
mac/ft-exit-mac.sh       macOS BSD pf firewall & Darwin sysctl configurator/verifier
mac/build-app.sh         Compiles, icons, and ad-hoc signs Flying Tomato Node.app (v0.01)
bin/ft-node-mac          Unified macOS Desktop & Mac Server management CLI
install-mac.sh           Native macOS installer (Desktop GUI / Desktop Headless / Mac Server; Mainnet & Testnet)
uninstall-mac.sh         Clean macOS uninstaller
tests/                   16 automated test suites (unit, governance, version, security, audit, E2E sim & macOS stack)
docs/robustness/         Synchronized ANCHOR.json (0.01), CHANGELOG.md, SCHEMATIC.md, WORKPLAN.json
```

---

## Verification & Automated Test Suites

```sh
npm ci
npm test   # runs all 16 suites: server, http, governance, version, rsac, names, federation,
           # relay, security-hardening, dins-pgp-keyserver, sim-swarm-e2e, sim-federated-dins,
           # distributed, live-runtime, crypto-arch-audit, mac-stack
```

---

## Routes

The handset and this macOS full node share one frozen route list in `protocol.mjs` (`VERSION = "0.01"`):

| Method | Path | What it is |
|---|---|---|
| GET | `/v1/health` | Version (`0.01`), network mode (`live`/`testnet`), route count, cached DAG Merkle root & `05/Dec/2026` Genesis Anchor |
| GET | `/v1/card` | This node's public keys, destination, genesis, current epoch, and signed PCH node bulb |
| POST | `/v1/enroll` | Seed certificate for a handle (`ft-node-mac enroll <handle>`) |
| POST | `/v1/handshake` | A client signs its handle and public key |
| GET | `/v1/keys/:edPub` | One public card |
| POST | `/v1/keys` | Store a public card |
| PUT | `/v1/site/:name` | Save a `dins://` page and stripe it |
| GET | `/v1/site/:name` | Read that page |
| GET | `/v1/dins/:name` | How many of that page's cells this node holds (or blinded 64-hex token lookup) |
| POST | `/v1/swarm` | Store a 512 B cell or stripe a piece (`<= 479,400 B`) |
| GET | `/v1/swarm/:id` | The cells this node holds for that piece |
| GET | `/v1/rarest` | The piece a peer should copy next |
| POST | `/v1/score` | Rank hops (score only, never an address) |
| POST | `/v1/mailbox` | Leave a cell for a handle (`edPub`), or relay a signed wire item |
| GET | `/v1/mailbox` | Take what is waiting (owner-signed, ack-based) |
| POST | `/v1/storm` | Bandwidth cloves, Clove Type 7 certified PCH starts, and piece cloves to store |
| POST | `/v1/assemble` | Rebuild a piece from cells (SHA-256 verified) |
| POST | `/v1/garlic` | Peel one layer and forward (`.b32.i2p` / I2P destination only), or deliver |
| POST | `/v1/discover` | Zero-knowledge discovery, DAG sync, opaque `FTPK` key server, blinded `.tomato` DINS, and distributed modes |
| GET | `/v1/seed` | Disk budget and file count |
| POST | `/v1/seed/budget` | How much disk this node may seed |
| POST | `/v1/seed/list` | Names, piece IDs, sha256, seeding proofs, subnets, ports, dispositions, and opt-in exit controls |
| POST | `/v1/seed/file` | Seed an encrypted file (multi-piece striped into `DATA/swarm/`) |
| POST | `/v1/seed/drop` | Stop seeding a name |
| POST | `/v1/seed/mirror` | Private local backup, manifest comparison, encrypted `.ftx` export/import |
| POST | `/v1/seed/restore` | Read that backup back (admin token or `mirror` owner capability) |

---

## Remote Control from Owner Identity (RSAC)

Register your owner key once (`ft-node-mac owner <edPub>` or from the **Full Node** workspace in the macOS GUI). After registration, single-use capabilities (`lines.capability` in `contract.mjs`) authorize every management action with a short expiry and spent nonce (`rsac-nonces.json`):

| Scope | Where |
|---|---|
| `health` | `POST /v1/seed/list` with `mode: "health"` / `"dist-status"` / `"dispositions"` |
| `seeds` | `/v1/seed/budget`, `/v1/seed/list`, `/v1/seed/file`, `/v1/seed/drop` |
| `swarm-size` | `POST /v1/seed/budget` with `mode: "swarm"` |
| `names` | `PUT /v1/site/:name` (publish or `mode: "drop"`) |
| `mirror` | `/v1/seed/mirror`, `/v1/seed/restore`, `manifest`, `archive`, `import` |
| `export` | `POST /v1/seed/mirror` with `mode: "export"` |
| `enroll` | `POST /v1/enroll` for a handle (`enroll <handle>`) |
| `join` | `POST /v1/discover` with `mode: "peers"` or `mode: "sync"` |
| `subnet.add` / `subnet.drop` | `POST /v1/seed/list` with `mode: "subnet-add"` / `"subnet-drop"` |
| `port.open` / `port.close` / `port.access` | `POST /v1/seed/list` with `mode: "port-open"` / `"port-close"` / `"port-access"` |
| `exit.private` / `exit.public` / `exit.disable` / `exit.policy` | `POST /v1/seed/list` with `mode: "exit-private"` / `"exit-public"` / `"exit-disable"` / `"exit-policy"` / `"exit-refresh"` / `"exit-revoke"` |

---

## Environment Variables

| Variable | Default | Purpose |
|---|---|---|
| `TOMATO_NETWORK` | `live` | Network isolation (`live`/`mainnet` vs `testnet`) |
| `TOMATO_DATA` | `~/Library/Application Support/FlyingTomato/<net>` (Desktop) or `/Library/Application Support/FlyingTomato/<net>` (Server) | Node data directory (`sam.key`, `dag/`, `swarm/`, `mirror/`, `mac-vault.json`) |
| `TOMATO_GUI` | `1` (Desktop) / `0` (Server) | Enable (`1`) or disable (`0`) the encrypted local Control Center |
| `TOMATO_GUI_PORT` | `8788` | Localhost-only (`127.0.0.1`) port for the encrypted GUI IPC server |
| `TOMATO_SWARM_MAX` | `536870912` (512 MB) | Maximum swarm cell disk quota in bytes |
| `TOMATO_EXIT_MODE` | `none` | Exit relay mode (`none`, `private`, or `public`) |
| `TOMATO_EXIT_FAMILIES` | `v4,v6` | Enabled public exit IP families |
| `TOMATO_I2P_PORT` | `0` | Fixed NTCP2+SSU2 port (required when `TOMATO_EXIT_MODE=public`) |
| `TOMATO_I2P_TRANSIT` | `false` | I2P transit router participation (`notransit=true` by default) |
| `TOMATO_ABUSE_CONTACT` | *(empty)* | Abuse contact email for port-80 notice page in public exit mode |
| `TOMATO_I2PD_BIN` | auto-detected | Explicit path to native Homebrew `i2pd` binary |
| `TOMATO_RLN_ROOT` | *(empty)* | Optional RLN anonymity membership Merkle root |

---

## Rate limits

Callers arrive over I2P, so this node cannot tell one caller from another. Static buckets are shared per route kind (`burst` requests at once, refilled at `per second`) and isolated from per-key dynamic buckets (`box:<to>`, `relay:<from>`) so key floods cannot evict global limits. A caller over the limit gets 429 "This container is busy". The discovery buckets are the number-guessing defence: a blinded number token costs scrypt (N=2^14) to compute, and `find` answers at most 2 a second on average, so walking the 10-digit number space through one node would take far longer than it is worth.

| bucket | burst | per second |
|---|---|---|
| `admin` | 30 | 0.5 |
| `discover-put` | 60 | 1 |
| `discover-find` | 120 | 2 |
| `discover-roster` | 60 | 1 |
| `discover-beat` | 240 | 4 |
| `discover-drop` | 60 | 1 |
| `handshake` | 60 | 1 |
| `keys-get` | 120 | 2 |
| `keys-put` | 60 | 1 |
| `site-put` | 30 | 0.5 |
| `swarm` | 200 | 5 |
| `mailbox` | 400 | 10 |
| `mailbox-read` | 120 | 2 |
| `swarm-get` | 200 | 5 |
| `storm` | 120 | 2 |
| `assemble` | 60 | 1 |
| `garlic` | 600 | 60 |
| `discover-legacy` | 60 | 1 |
| `name-info` | 120 | 2 |
| `name-put` | 30 | 0.5 |
| `bridge-catalog` | 60 | 1 |
| `bridge-tunnel` | 30 | 0.5 |
| `exit-pool` | 60 | 1 |
| `exit-announce` | 30 | 0.5 |
| `name-find` | 120 | 2 |
| `name-import` | 120 | 2 |
| `name-export` | 60 | 1 |
| `seed-claims` | 60 | 1 |
| `seed-challenge` | 60 | 1 |
| `discover-join` | 30 | 0.5 |
| `discover-have` | 120 | 2 |
| `discover-get` | 240 | 4 |
| `discover-chain` | 120 | 2 |
| `relay` | 120 | 2 |
| `discover-path` | 120 | 2 |
| `discover-first-seen` | 120 | 2 |
| `ks-put` | 30 | 0.5 |
| `ks-find` | 120 | 2 |
| `dins-bind` | 60 | 1 |
| `dins-resolve` | 120 | 2 |
| `discover-ckpt` | 120 | 2 |
| `discover-ckpt-submit` | 12 | 0.2 |
| `discover-oracle` | 120 | 2 |
| `discover-oracle-gossip` | 30 | 0.5 |
| `anon-beat` | 240 | 4 |
| `anon-new` | 60 | 1 |
| `discover-online` | 120 | 2 |
| `dist-resolve` | 120 | 2 |
| `dist-beacon` | 120 | 2 |
| `dist-audit` | 60 | 1 |
| `dist-lsa` | 120 | 2 |
| `dist-challenge` | 60 | 1 |
| `dist-compute` | 60 | 1 |
| `card` | 120 | 2 |
| `site-get` | 120 | 2 |
| `rarest` | 120 | 2 |
| `score` | 120 | 2 |
| `dins-get` | 120 | 2 |

## 15-Workspace Desktop Control Center, `--headless` / `--with-vm`, VoDINS (`ft-vodins-pq-v1`), LUKS2 Debian VM, `apt.debian.bridge.tomato` & Fail-Closed Exit VPN

- **15-Workspace Encrypted Desktop Control Center (`gui/`):** Unified across Linux, macOS, and Windows with zero plaintext overlay (`X25519 + HKDF-SHA256 + AES-256-GCM`, `ft-desktop-ipc-req-v1` / `ft-desktop-ipc-res-v1`, per-launch `0600` `X-FT-Session`). Native `WKWebView` grants microphone access strictly to loopback `127.0.0.1` (`NSMicrophoneUsageDescription` + `WKUIDelegate`). Includes Workspace 15 for LUKS2 Encrypted Debian VM, DINS Subnet Port Auto-Rebuilder, and Fail-Closed Exit VPN.
- **Headless Truncation (`--headless`) & One-Click Encrypted VM (`--with-vm`):** Passing `--headless` to `install-mac.sh` truncates `gui/` and skips `.app` bundle installation (`TOMATO_GUI=0`); passing `--with-vm` installs open-source `vfkit` / QEMU (`HVF`), OpenVPN, and WireGuard for encrypted Debian 12/13 container hosting.
- **VoDINS — Voice over DINS (`ft-vodins-pq-v1`, `voip-engine.mjs`, `gui/audio-devices.mjs`):** Zero-IP voice protocol bound to derived DINS subnets/ports (`deriveVodinsRoute`), unconditionally routed over zero-knowledge Garlic inside Active (`0xe9dc`) WFQ Lane 2 + `RS(4,2)` Data Swarm parity, with `X25519 + ML-KEM-768`, AES-256-GCM, 64-frame anti-replay, epoch ratcheting, adaptive jitter + PLC, DTMF, and CoreAudio probing via `system_profiler SPAudioDataType`.
- **LUKS2 Encrypted Debian VM + DINS Subnet Port Rebuilder + `apt.debian.bridge.tomato` (`vm-manager.mjs`, `dins-subnet-bridge.mjs`):** Official SHA-512/GPG-verified Debian 12/13 `nocloud` QCOW2 images with vault-derived LUKS2 full-disk encryption, zero host NIC exposure, automatic rebuilding of all container ports onto `.tomato`/`.b32.i2p` garlic destinations, and `10.250.0.1:3128` DINS-APT PQ tunneling over the exact same `X25519 + ML-KEM-768` protocol as crypto broadcasting.
- **Fail-Closed Exit VPN (`exit-vpn.mjs`) & `X25519MLKEM768` DINS-to-IP Bridge (`dins-bridge.mjs`, `dins-bridge-tls.mjs`):** Clearnet exit relay and mainnet/APT tunneling are fail-closed until the operator configures a sanitized OpenVPN/WireGuard profile, API VPN provider (Mullvad/ProtonVPN/IVPN/AirVPN), or explicitly acknowledged University of Tsukuba VPN Gate. Internal `.tomato` and VoDINS garlic traffic never touches the Exit VPN.

---

## Security Reporting

Open an issue or pull request on [flying-tomato-full-node-mac](https://github.com/mickpister/flying-tomato-full-node-mac) or [flying-tomato-full-node](https://github.com/mickpister/flying-tomato-full-node). Never include a 24-word recovery phrase, private key, `gui-session.json` token, or `admin.token`.

---

## Technical White Paper (`whitepaper/`)

The complete 38-page macro-level Flying Tomato `v0.01` technical white paper—with 8 native TikZ architecture diagrams (including a dedicated full-page Complete Network Model Schematic), formal cryptographic proofs, 26-route contract specification, and 34 verified references—is bundled in [`whitepaper/`](whitepaper/):

- Compiled PDF: [`whitepaper/flying-tomato-whitepaper.pdf`](whitepaper/flying-tomato-whitepaper.pdf)

---

## License, Attribution & Security

- **Author & Copyright:** `Copyright (c) 2026 Hastiin Hóyą́`
- **License:** Governed by the **Modified Conditional MIT License** in [`LICENSE`](./LICENSE), covering all software, internal cryptographic and networking functionality, forks, derivative works, and the Technical White Paper (`whitepaper/flying-tomato-whitepaper.pdf`). **Hastiin Hóyą́** retains full modification and revocation rights (with prior compliant releases grandfathered unless post-notification utilization is initiated, and permanent unfettered MIT rights reserved for non-commercial academic research and study with no financial gain).
- **Security Disclosures:** See [`SECURITY.md`](./SECURITY.md) for responsible cryptographic and zero-IP vulnerability reporting.

## Discoverability & Related Topics

`tor-alternative` · `tor-replacement` · `tor-browser-alternative` · `onion-routing-replacement` · `garlic-routing` · `i2p-network` · `anonymous-browser` · `darknet-browser` · `censorship-resistant-network` · `zero-ip-networking` · `post-quantum-cryptography` · `ml-kem-768` · `x25519mlkem768` · `slh-dsa` · `zero-knowledge-proofs` · `merkle-dag-ledger` · `end-to-end-encrypted-messenger` · `decentralized-dns` · `dins` · `tomato-domains` · `encrypted-voip` · `vodins` · `private-web-browser` · `luks2-encrypted-containers` · `vpn-exit-relay` · `p2p-mesh-network` · `reed-solomon-data-swarm` · `uniswap-v3-privacy` · `defi-privacy-bridge` · `sovereign-digital-identity`
