import Foundation
import WebKit
import Network

@MainActor
final class AccountStore: ObservableObject {
    @Published var accounts: [Account] = [] { didSet { save() } }
    @Published var selectedID: UUID? {
        didSet { UserDefaults.standard.set(selectedID?.uuidString, forKey: "selectedID") }
    }

    /// WebView per akun dipertahankan hidup supaya pindah akun tidak
    /// memuat ulang halaman dan tidak mengakhiri sesi.
    private var webViews: [UUID: WKWebView] = [:]

    private let accountsKey = "accounts.v1"
    static let homeURL = URL(string: "https://muse.ai")!

    init() {
        if let data = UserDefaults.standard.data(forKey: accountsKey),
           let decoded = try? JSONDecoder().decode([Account].self, from: data),
           !decoded.isEmpty {
            accounts = decoded
        } else {
            accounts = [Account(name: "Akun 1")]
        }
        if let raw = UserDefaults.standard.string(forKey: "selectedID"),
           let uuid = UUID(uuidString: raw),
           accounts.contains(where: { $0.id == uuid }) {
            selectedID = uuid
        } else {
            selectedID = accounts.first?.id
        }
    }

    var selected: Account? { accounts.first { $0.id == selectedID } }

    func addAccount() {
        let account = Account(name: "Akun \(accounts.count + 1)")
        accounts.append(account)
        selectedID = account.id
    }

    func delete(_ account: Account) {
        accounts.removeAll { $0.id == account.id }
        webViews[account.id] = nil
        // Hapus data sesi akun ini dari penyimpanan persistennya.
        WKWebsiteDataStore(forIdentifier: account.id)
            .removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                        modifiedSince: .distantPast) { }
        if selectedID == account.id { selectedID = accounts.first?.id }
        if accounts.isEmpty { addAccount() }
    }

    func update(_ account: Account) {
        guard let index = accounts.firstIndex(where: { $0.id == account.id }) else { return }
        let proxyChanged = accounts[index].proxyType != account.proxyType
            || accounts[index].proxyHost != account.proxyHost
            || accounts[index].proxyPort != account.proxyPort
        accounts[index] = account
        if proxyChanged {
            applyProxy(for: account)
            webViews[account.id]?.reload()
        }
    }

    // MARK: - WebView per akun

    func webView(for account: Account) -> WKWebView {
        if let existing = webViews[account.id] { return existing }

        let config = WKWebViewConfiguration()
        // Data store persisten terpisah per akun (iOS 17+): cookie/sesi
        // tiap akun awet dan tidak saling mengganggu.
        config.websiteDataStore = WKWebsiteDataStore(forIdentifier: account.id)
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black

        applyProxy(for: account)
        webView.load(URLRequest(url: Self.homeURL))
        webViews[account.id] = webView
        return webView
    }

    func reloadSelected() {
        guard let account = selected else { return }
        webView(for: account).reload()
    }

    func goHome() {
        guard let account = selected else { return }
        webView(for: account).load(URLRequest(url: Self.homeURL))
    }

    // MARK: - Proxy per akun

    /// Proxy per-akun di dalam app (iOS 17+). Efeknya seperti VPN untuk
    /// akun itu saja; ini bukan VPN sistem (butuh entitlement berbayar).
    func applyProxy(for account: Account) {
        let store = WKWebsiteDataStore(forIdentifier: account.id)
        guard account.proxyType != .none,
              !account.proxyHost.trimmingCharacters(in: .whitespaces).isEmpty,
              account.proxyPort > 0, account.proxyPort <= 65535,
              let port = NWEndpoint.Port(rawValue: UInt16(account.proxyPort)) else {
            store.proxyConfigurations = []
            return
        }
        let endpoint = NWEndpoint.hostPort(
            host: NWEndpoint.Host(account.proxyHost.trimmingCharacters(in: .whitespaces)),
            port: port
        )
        switch account.proxyType {
        case .http:
            store.proxyConfigurations = [ProxyConfiguration(httpCONNECTProxy: endpoint)]
        case .socks5:
            store.proxyConfigurations = [ProxyConfiguration(socksv5Proxy: endpoint)]
        case .none:
            store.proxyConfigurations = []
        }
    }

    // MARK: - Simpan

    private func save() {
        if let data = try? JSONEncoder().encode(accounts) {
            UserDefaults.standard.set(data, forKey: accountsKey)
        }
    }
}
