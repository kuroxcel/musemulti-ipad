import Foundation

/// Cari Proxy Hidup per negara — port mekanisme Android (ProxyManager.findLive).
///
/// Preset statis cepat mati, jadi aplikasi mengambil daftar terbaru dari
/// Geonode lalu MENGETES tiap kandidat dari iPad ini sendiri (request HTTPS
/// ke api.ipify.org lewat proxy itu). Yang tampil "hidup" berarti benar-benar
/// bisa dipakai saat itu juga dari jaringan pengguna. Daftar cadangan
/// tertanam dipakai bila Geonode tidak terjangkau.
enum ProxyCountry: String, CaseIterable, Identifiable {
    case jp = "JP"
    case ca = "CA"
    case us = "US"
    case sg = "SG"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .jp: return "Jepang"
        case .ca: return "Kanada"
        case .us: return "USA"
        case .sg: return "Singapore"
        }
    }
    var flag: String {
        switch self {
        case .jp: return "🇯🇵"
        case .ca: return "🇨🇦"
        case .us: return "🇺🇸"
        case .sg: return "🇸🇬"
        }
    }
}

struct ProxyCandidate: Identifiable, Equatable {
    let host: String
    let port: Int
    var ok: Bool? = nil        // nil = belum dites
    var exitIP: String = ""
    var ms: Int = 0
    var id: String { "\(host):\(port)" }
}

enum ProxyFinder {

    // Daftar cadangan tertanam (Geonode, diperbarui saat build 16 Des 2026;
    // uptime 97–100% dan terakhir dicek Geonode <2 jam sebelum build).
    // Kanada 165.154.162.73:8888 pernah terverifikasi hidup oleh Kuro.
    static let fallback: [ProxyCountry: [(String, Int)]] = [
        .jp: [("172.104.82.216", 18080), ("47.79.42.41", 3128), ("97.74.87.226", 80),
              ("64.176.55.231", 8886), ("162.43.106.22", 60000), ("154.92.133.66", 8080),
              ("202.182.96.178", 10087), ("172.237.11.129", 3128)],
        .ca: [("165.154.162.73", 8888), ("38.49.210.113", 8118), ("96.44.137.126", 8118),
              ("38.49.210.122", 8118), ("51.222.30.140", 3128), ("54.39.158.138", 3128),
              ("192.99.44.178", 3128), ("209.97.204.2", 8080)],
        .us: [("64.188.29.191", 8080), ("107.6.73.191", 3128), ("34.43.46.91", 80),
              ("34.122.187.196", 80), ("31.59.40.236", 8080), ("47.89.184.18", 3128),
              ("20.98.234.24", 8080), ("108.170.12.14", 80)],
        .sg: [("68.183.185.51", 8118), ("188.166.197.213", 3128), ("139.59.103.183", 80),
              ("139.99.121.31", 18080), ("15.235.140.52", 3128), ("47.236.104.43", 8118),
              ("43.153.199.126", 8888), ("50.7.252.2", 8088)],
    ]

    /// Ambil kandidat terbaru dari Geonode; gagal/kosong → daftar cadangan.
    static func fetchCandidates(_ country: ProxyCountry) async -> (list: [ProxyCandidate], source: String) {
        let urlString = "https://proxylist.geonode.com/api/proxy-list?limit=100&page=1"
            + "&sort_by=lastChecked&sort_type=desc&protocols=http%2Chttps&country=\(country.rawValue)"
        if let url = URL(string: urlString) {
            var request = URLRequest(url: url)
            request.timeoutInterval = 15
            request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            if let (data, _) = try? await URLSession.shared.data(for: request),
               let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let rows = root["data"] as? [[String: Any]] {
                var scored: [(host: String, port: Int, score: Double)] = []
                for row in rows {
                    guard row["country"] as? String == country.rawValue,
                          let ip = row["ip"] as? String,
                          let port = Int(row["port"] as? String ?? ""),
                          let up = row["upTime"] as? Double, up >= 85 else { continue }
                    let elite = (row["anonymityLevel"] as? String) == "elite" ? 1000.0 : 0
                    scored.append((ip, port, up + elite))
                }
                var list = scored.sorted { $0.score > $1.score }
                    .prefix(14)
                    .map { ProxyCandidate(host: $0.host, port: $0.port) }
                if country == .ca, !list.contains(where: { $0.host == "165.154.162.73" }) {
                    list.insert(ProxyCandidate(host: "165.154.162.73", port: 8888), at: 0)
                }
                if !list.isEmpty { return (Array(list.prefix(15)), "Geonode (terbaru)") }
            }
        }
        let seed = (fallback[country] ?? []).map { ProxyCandidate(host: $0.0, port: $0.1) }
        return (seed, "daftar cadangan tertanam (Geonode tidak terjangkau)")
    }

    /// Tes satu proxy: request HTTPS ke api.ipify.org lewat proxy HTTP CONNECT.
    /// Berhasil = proxy hidup dan IP keluar terbaca.
    static func test(_ candidate: ProxyCandidate) async -> ProxyCandidate {
        var result = candidate
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 7
        config.timeoutIntervalForResource = 9
        // Kunci CFNetwork ditulis literal agar tidak bergantung ketersediaan
        // konstanta kCFNetworkProxies* di Swift.
        config.connectionProxyDictionary = [
            "HTTPEnable": true,
            "HTTPProxy": candidate.host,
            "HTTPPort": candidate.port,
            "HTTPSEnable": true,
            "HTTPSProxy": candidate.host,
            "HTTPSPort": candidate.port,
        ]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let start = Date()
        do {
            let (data, response) = try await session.data(from: URL(string: "https://api.ipify.org")!)
            let body = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            result.ms = Int(Date().timeIntervalSince(start) * 1000)
            result.ok = (200...299).contains(code) && !body.isEmpty
            result.exitIP = result.ok == true ? body : ""
        } catch {
            result.ms = Int(Date().timeIntervalSince(start) * 1000)
            result.ok = false
        }
        return result
    }
}
