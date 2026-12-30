import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: LedgerStore
    @State private var isPresentingLedgerSheet = false

    var body: some View {
        TabView {
            LedgerManagementView(isPresentingLedgerSheet: $isPresentingLedgerSheet)
                .tabItem { Label("账本", systemImage: "books.vertical") }

            AddExpenseView()
                .tabItem { Label("记录", systemImage: "plus.circle") }

            ExpenseListView()
                .tabItem { Label("列表", systemImage: "list.bullet") }

            OverviewView()
                .tabItem { Label("概览", systemImage: "chart.pie") }

            SettlementManagementView()
                .tabItem { Label("结清", systemImage: "checkmark.seal") }
        }
        .sheet(isPresented: $isPresentingLedgerSheet) {
            LedgerCreationView()
                .interactiveDismissDisabled(store.ledgers.isEmpty)
        }
        .onAppear {
            if store.currentLedger == nil {
                isPresentingLedgerSheet = true
            }
        }
        .onChange(of: store.currentLedger?.id) { _, newValue in
            if newValue == nil {
                isPresentingLedgerSheet = true
            }
        }
    }
}

private struct LedgerManagementView: View {
    @EnvironmentObject private var store: LedgerStore
    @Binding var isPresentingLedgerSheet: Bool

    private var ledgers: [Ledger] {
        store.ledgers.sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            List {
                if let currentLedger = store.currentLedger {
                    Section("当前账本") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(currentLedger.name)
                                .font(.headline)
                            Text("\(currentLedger.kind.rawValue) · \(currentLedger.participantCount) 人")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if let members = currentLedger.members {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 14) {
                                        ForEach(members) { member in
                                            VStack {
                                                MemberAvatarView(avatar: member.avatar)
                                                    .frame(width: 48, height: 48)
                                                Text(member.name).font(.caption)
                                            }
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            } else {
                                Text(currentLedger.participantNames.joined(separator: "、"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("全部账本") {
                    if ledgers.isEmpty {
                        ContentUnavailableView("还没有账本", systemImage: "books.vertical")
                    } else {
                        ForEach(ledgers) { ledger in
                            Button {
                                store.selectLedger(id: ledger.id)
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(ledger.name)
                                            .foregroundStyle(.primary)
                                        Text("\(ledger.kind.rawValue) · \(ledger.participantCount) 人")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    if ledger.id == store.currentLedger?.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.tint)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("账本")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isPresentingLedgerSheet = true
                    } label: {
                        Label("新建账本", systemImage: "plus")
                    }
                }
            }
        }
    }
}
