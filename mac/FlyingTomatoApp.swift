// Native macOS Menu Bar + Hardened WKWebView Shell for Flying Tomato Full Node (v0.01).
// Compiled on macOS by `mac/build-app.sh` with Cocoa, WebKit, and Security frameworks.
//
// Security boundaries:
//  - Non-persistent WKWebsiteDataStore (zero WebKit disk caching of decrypted vault/chat UI).
//  - Strict WKNavigationDelegate blocking every external/clearnet/file URL (127.0.0.1:<guiPort> ONLY).
//  - Reads 0600 `<dataDir>/gui-session.json` natively and injects the per-launch 256-bit session token +
//    ephemeral X25519 server pubkey at document start so WKWebView speaks end-to-end encrypted IPC.
//  - Provides native macOS Keychain Services bridge (`ftNative`) for hardware-backed vault unlock.
import Cocoa
import Security
import WebKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private var window: NSWindow?
    private var webView: WKWebView?
    private var statusItem: NSStatusItem?
    private let keychainService = "com.flyingtomato.node.vault"

    private var guiPort: Int {
        if let raw = ProcessInfo.processInfo.environment["TOMATO_GUI_PORT"], let p = Int(raw), p > 0 {
            return p
        }
        return 8788
    }

    private var networkName: String {
        let raw = (ProcessInfo.processInfo.environment["TOMATO_NETWORK"] ?? "live").lowercased()
        return raw == "testnet" ? "testnet" : "live"
    }

    private func candidateDataDirs() -> [String] {
        return [
            ProcessInfo.processInfo.environment["TOMATO_DATA"],
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support/FlyingTomato/\(networkName)")
                .path,
            "/Library/Application Support/FlyingTomato/\(networkName)"
        ].compactMap { $0 }
    }

    private func loadSessionDescriptor() -> (port: Int, token: String, serverXPub: String)? {
        for dir in candidateDataDirs() {
            let file = (dir as NSString).appendingPathComponent("gui-session.json")
            guard let data = try? Data(contentsOf: URL(fileURLWithPath: file)),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let token = obj["sessionToken"] as? String,
                  let pub = obj["serverXPub"] as? String else {
                continue
            }
            let p = (obj["port"] as? Int) ?? guiPort
            return (p, token, pub)
        }
        return nil
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        openControlWindow()
    }

    private func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "FT Node"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Flying Tomato", action: #selector(openControlWindow), keyEquivalent: "o"))
        menu.addItem(NSMenuItem(title: "Lock Vault", action: #selector(lockVault), keyEquivalent: "l"))
        menu.addItem(NSMenuItem(title: "Copy I2P Destination", action: #selector(copyDestination), keyEquivalent: "c"))
        menu.addItem(NSMenuItem(title: "Reload Encrypted Session", action: #selector(reloadWebView), keyEquivalent: "r"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit GUI (Full Node Keeps Running)", action: #selector(quitApp), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }

    private func buildSessionScript() -> WKUserScript? {
        guard let session = loadSessionDescriptor() else { return nil }
        let payload: [String: Any] = [
            "sessionToken": session.token,
            "serverXPub": session.serverXPub,
            "network": networkName,
            "nativeMac": true
        ]
        guard let json = try? JSONSerialization.data(withJSONObject: payload),
              let jsonStr = String(data: json, encoding: .utf8) else {
            return nil
        }
        let js = "Object.defineProperty(window, '__FT_NATIVE_SESSION__', { value: Object.freeze(\(jsonStr)), writable: false, configurable: false });"
        return WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true)
    }

    @objc private func openControlWindow() {
        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let rect = NSRect(x: 0, y: 0, width: 1240, height: 820)
        let win = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.minSize = NSSize(width: 960, height: 640)
        win.center()
        win.title = "Flying Tomato v0.01 — macOS Full Node (\(networkName.uppercased()))"
        win.delegate = self

        let controller = WKUserContentController()
        controller.add(self, name: "ftNative")
        if let script = buildSessionScript() {
            controller.addUserScript(script)
        }

        let config = WKWebViewConfiguration()
        config.userContentController = controller
        config.websiteDataStore = WKWebsiteDataStore.nonPersistent()

        let wv = WKWebView(frame: rect, configuration: config)
        wv.navigationDelegate = self
        wv.uiDelegate = self
        let targetPort = loadSessionDescriptor()?.port ?? guiPort
        if let url = URL(string: "http://127.0.0.1:\(targetPort)/") {
            wv.load(URLRequest(url: url))
        }
        win.contentView = wv
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        window = win
        webView = wv
    }

    // Grant microphone capture strictly to the authenticated 127.0.0.1:<guiPort> origin for PQ VoIP calls
    @available(macOS 12.0, *)
    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        let expectedPort = loadSessionDescriptor()?.port ?? guiPort
        if type == .microphone, origin.protocol == "http", origin.host == "127.0.0.1", origin.port == expectedPort {
            decisionHandler(.grant)
            return
        }
        decisionHandler(.deny)
    }

    // Strict navigation policy: refuse ALL clearnet/external/file URLs; allow ONLY loopback 127.0.0.1:<port>
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }
        let expectedPort = loadSessionDescriptor()?.port ?? guiPort
        if url.scheme == "http", url.host == "127.0.0.1", (url.port ?? 80) == expectedPort {
            decisionHandler(.allow)
            return
        }
        decisionHandler(.cancel)
    }

    // Native macOS Keychain & Clipboard bridge for the integrated GUI
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "ftNative", let dict = message.body as? [String: Any], let op = dict["op"] as? String else {
            return
        }
        let reqId = dict["id"] as? String ?? ""
        if op == "copy", let text = dict["text"] as? String {
            let pb = NSPasteboard.general
            pb.clearContents()
            pb.setString(text, forType: .string)
            replyNative(reqId: reqId, result: ["ok": true])
            return
        }
        if op == "keychainSet", let secret = dict["secret"] as? String {
            let ok = keychainWrite(account: "vault-\(networkName)", secret: secret)
            replyNative(reqId: reqId, result: ["ok": ok])
            return
        }
        if op == "keychainGet" {
            let val = keychainRead(account: "vault-\(networkName)")
            replyNative(reqId: reqId, result: ["ok": val != nil, "secret": val ?? ""])
            return
        }
        if op == "keychainDelete" {
            keychainDelete(account: "vault-\(networkName)")
            replyNative(reqId: reqId, result: ["ok": true])
            return
        }
    }

    private func replyNative(reqId: String, result: [String: Any]) {
        guard !reqId.isEmpty,
              let data = try? JSONSerialization.data(withJSONObject: result),
              let json = String(data: data, encoding: .utf8) else { return }
        let safeId = reqId.filter { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }
        webView?.evaluateJavaScript("window.__ftNativeResolve && window.__ftNativeResolve('\(safeId)', \(json));", completionHandler: nil)
    }

    private func keychainWrite(account: String, secret: String) -> Bool {
        keychainDelete(account: account)
        guard let data = secret.data(using: .utf8) else { return false }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    private func keychainRead(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var out: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &out) == errSecSuccess,
              let data = out as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func keychainDelete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }

    @objc private func lockVault() {
        webView?.evaluateJavaScript("window.__ftLockVault && window.__ftLockVault();", completionHandler: nil)
    }

    @objc private func copyDestination() {
        for dir in candidateDataDirs() {
            let file = (dir as NSString).appendingPathComponent("destination.txt")
            if let text = try? String(contentsOfFile: file, encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines),
               !text.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(text, forType: .string)
                return
            }
        }
    }

    @objc private func reloadWebView() {
        guard let wv = webView else { return }
        wv.configuration.userContentController.removeAllUserScripts()
        if let script = buildSessionScript() {
            wv.configuration.userContentController.addUserScript(script)
        }
        let targetPort = loadSessionDescriptor()?.port ?? guiPort
        if let url = URL(string: "http://127.0.0.1:\(targetPort)/") {
            wv.load(URLRequest(url: url))
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        sender.orderOut(nil)
        return false
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
