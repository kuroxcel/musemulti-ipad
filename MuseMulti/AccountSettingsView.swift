import SwiftUI

struct AccountSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Account
    @State private var portText: String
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
                    Button("Batal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simpan") {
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
}
