import SwiftUI

struct AccountSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Account
    @State private var portText: String
    @State private var searching: ProxyCountry?
    @State private var searchStatus: String = ""
    @State private var results: [ProxyCandidate] = []
    @State private var searchTask: Task<Void, Never>?
    let onSave: (Account) -> Void

    init(account: Account, onSave: @escaping (Account) -> Void) {
        _draft = State(initialValue: account)
        _portText = State(initialValue: account.proxyPort > 0 ? String(account.proxyPort) : "")
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Akun") {
                    TextField("Nama akun", text: $draft.name)
                        .autocorrectionDisabled()
                }

                Section {
                    ForEach(ProxyCountry.allCases) { country in
                        Button {
                            search(country)
                        } label: {
                            HStack {
                                Text("\(country.flag) Proxy \(country.label)")
                                Spacer()
                                if searching == country {
                                    ProgressView()
                                } else {
                                    Text("Cari yang Hidup")
                                        .font(.caption.bold())
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .disabled(searching != nil)
                    }
                    if !searchStatus.isEmpty {
                        Text(searchStatus)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(results) { candidate in
                        Button {
                            apply(candidate)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: candidate.ok == true
                                      ? "checkmark.circle.fill" : "xmark.circle")
                                    .foregroundStyle(candidate.ok == true ? .green : .gray)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("\(candidate.host):\(candidate.port)")
                                        .font(.subheadline.monospaced())
                                    if candidate.ok == true {
                                        Text("Hidup • IP keluar \(candidate.exitIP) • \(candidate.ms) ms")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if candidate.ok == true {
                                    Text("Pakai")
                                        .font(.caption.bold())
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .disabled(candidate.ok != true)
                    }
                } header: {
                    Text("Proxy Server Negara")
                } footer: {
                    Text("Ketuk negara untuk mencari proxy yang benar-benar hidup: aplikasi mengambil daftar terbaru lalu mengetesnya satu per satu dari iPad ini. Proxy publik cepat mati, jadi hasil tes saat itu juga yang berlaku. Ketuk proxy hijau untuk memakainya di akun ini, lalu Simpan.")
                }

                Section {
                    Picker("Tipe Proxy", selection: $draft.proxyType) {
                        ForEach(ProxyType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    if draft.proxyType != .none {
                        TextField("Host proxy (mis. 165.154.162.73)", text: $draft.proxyHost)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .keyboardType(.URL)
                        TextField("Port (mis. 8888)", text: $portText)
                            .keyboardType(.numberPad)
                    }
                } header: {
                    Text("Proxy / VPN Per Akun")
                } footer: {
                    Text("Proxy ini hanya berlaku untuk akun ini di dalam aplikasi — efeknya seperti VPN untuk akun tersebut (mis. ganti negara). Ini bukan VPN sistem; untuk VPN seluruh iPad pakai aplikasi VPN terpisah seperti Proton VPN atau Windscribe.")
                }
            }
            .navigationTitle("Pengaturan Akun")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") {
                        searchTask?.cancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simpan") {
                        searchTask?.cancel()
                        draft.proxyPort = Int(portText) ?? 0
                        if draft.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            draft.name = "Akun"
                        }
                        onSave(draft)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func apply(_ candidate: ProxyCandidate) {
        draft.proxyType = .http
        draft.proxyHost = candidate.host
        draft.proxyPort = candidate.port
        portText = String(candidate.port)
        searchStatus = "Dipilih: \(candidate.host):\(candidate.port). Ketuk Simpan untuk menerapkan ke akun ini."
    }

    private func search(_ country: ProxyCountry) {
        searchTask?.cancel()
        searching = country
        results = []
        searchStatus = "Mengambil daftar proxy \(country.label) terbaru…"
        searchTask = Task {
            let (candidates, source) = await ProxyFinder.fetchCandidates(country)
            if Task.isCancelled { return }
            await MainActor.run {
                searchStatus = "Mengetes \(candidates.count) kandidat (\(source))…"
            }
            var tested: [ProxyCandidate] = []
            for candidate in candidates {
                if Task.isCancelled { return }
                let result = await ProxyFinder.test(candidate)
                tested.append(result)
                let alive = tested.filter { $0.ok == true }.count
                await MainActor.run {
                    // Yang hidup di atas, tercepat dulu.
                    results = tested.sorted {
                        ($0.ok == true ? 0 : 1, $0.ms) < ($1.ok == true ? 0 : 1, $1.ms)
                    }
                    searchStatus = "\(alive) hidup dari \(tested.count) dites (\(source))."
                }
            }
            await MainActor.run {
                let alive = tested.filter { $0.ok == true }.count
                searchStatus = alive > 0
                    ? "\(alive) hidup dari \(tested.count) dites (\(source)). Ketuk yang hijau untuk memakai."
                    : "Tidak ada yang hidup dari \(tested.count) dites (\(source)). Coba lagi nanti atau negara lain."
                searching = nil
            }
        }
    }
}
