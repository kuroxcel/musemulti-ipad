import Foundation

enum ProxyType: String, Codable, CaseIterable, Identifiable {
    case none = "Tanpa Proxy"
    case http = "HTTP CONNECT"
    case socks5 = "SOCKS5"
    var id: String { rawValue }
}

struct Account: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var name: String
    var proxyType: ProxyType = .none
    var proxyHost: String = ""
    var proxyPort: Int = 0

    var proxySummary: String {
        switch proxyType {
        case .none: return "Tanpa proxy"
        case .http, .socks5:
            return proxyHost.isEmpty ? proxyType.rawValue : "\(proxyType.rawValue) \(proxyHost):\(proxyPort)"
        }
    }
}
