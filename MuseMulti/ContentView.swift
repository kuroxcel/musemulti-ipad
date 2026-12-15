import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: AccountStore
    @State private var editingAccount: Account?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            sidebar
        } detail: {
            detail
        }
        .sheet(item: $editingAccount) { account in
            AccountSettingsView(account: account) { updated in
                store.update(updated)
            }
        }
    }

    // MARK: - Sidebar akun

    private var sidebar: some View {
        List(selection: $store.selectedID) {
            ForEach(store.accounts) { account in
                HStack(spacing: 10) {
                    Circle()
                        .fill(account.id == store.selectedID ? Color.green : Color.gray.opacity(0.4))
                        .frame(width: 9, height: 9)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(account.name)
                            .font(.headline)
                            .lineLimit(1)
                        Text(account.proxySummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    if account.id == store.selectedID {
                        Text("Aktif")
                            .font(.caption2.bold())
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.green.opacity(0.2), in: Capsule())
                            .foregroundStyle(.green)
                    }
                }
                .tag(account.id)
                .contextMenu {
                    Button {
                        editingAccount = account
                    } label: {
                        Label("Pengaturan Akun", systemImage: "gearshape")
                    }
                    Button(role: .destructive) {
                        store.delete(account)
                    } label: {
                        Label("Hapus Akun", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        store.delete(account)
                    } label: {
                        Label("Hapus", systemImage: "trash")
                    }
                    Button {
                        editingAccount = account
                    } label: {
                        Label("Atur", systemImage: "gearshape")
                    }
                    .tint(.blue)
                }
            }
        }
        .navigationTitle("Muse Multi")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    store.addAccount()
                } label: {
                    Label("Tambah Akun", systemImage: "plus")
                }
            }
        }
    }

    // MARK: - Detail webview

    @ViewBuilder
    private var detail: some View {
        if let account = store.selected {
            WebViewContainer(webView: store.webView(for: account))
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(account.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button {
                            store.goHome()
                        } label: {
                            Label("Buka muse.ai", systemImage: "house")
                        }
                        Button {
                            store.reloadSelected()
                        } label: {
                            Label("Muat Ulang", systemImage: "arrow.clockwise")
                        }
                        Button {
                            editingAccount = account
                        } label: {
                            Label("Pengaturan Akun", systemImage: "gearshape")
                        }
                    }
                }
                .id(account.id)
        } else {
            ContentUnavailableView(
                "Belum Ada Akun",
                systemImage: "person.crop.circle.badge.plus",
                description: Text("Ketuk tombol + untuk menambah akun.")
            )
        }
    }
}
