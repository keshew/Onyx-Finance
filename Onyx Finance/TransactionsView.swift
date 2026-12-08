import SwiftUI

struct TransactionsView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var query = ""
    @State private var type: TxType?
    @State private var showAdd = false
    @State private var accountID: UUID?
    private var filtered: [Transaction] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return vm.transactionsSortedDesc().filter { tx in
            (type == nil || tx.type == type) && (accountID == nil || tx.accountId == accountID || tx.toAccountId == accountID)
            && (q.isEmpty || [tx.note, vm.category(for: tx.categoryId)?.name ?? "", vm.account(for: tx.accountId)?.name ?? "", vm.account(for: tx.toAccountId)?.name ?? ""].contains { $0.lowercased().contains(q) })
        }
    }
    private var days: [Date] { Array(Set(filtered.map { Calendar.current.startOfDay(for: $0.date) })).sorted(by: >) }

    var body: some View {
        ZStack {
            PremiumBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    ScreenHeading(eyebrow: "Every little move", title: "Your activity.", accessory: "arrow.up.arrow.down").onyxEntrance()
                    HStack(spacing: 10) {
                        SearchField(text: $query)
                        Button { showAdd = true; Haptics.lightImpact() } label: {
                            Image(systemName: "plus").font(.system(size: 20, weight: .semibold)).foregroundStyle(Theme.bg0)
                                .frame(width: 48, height: 48).background(Theme.accent, in: RoundedRectangle(cornerRadius: 16))
                        }.buttonStyle(OnyxButtonStyle()).accessibilityLabel("Add transaction")
                    }
                    HStack {
                        Picker("Transaction type", selection: $type) {
                            Text("All types").tag(TxType?.none)
                            Text("Expenses").tag(TxType?.some(.expense))
                            Text("Income").tag(TxType?.some(.income))
                            Text("Transfers").tag(TxType?.some(.transfer))
                        }.tint(Theme.accent)
                        Spacer()
                        Picker("Account", selection: $accountID) {
                            Text("All accounts").tag(UUID?.none)
                            ForEach(vm.state.accounts) { Text($0.name).tag(Optional($0.id)) }
                        }.tint(Theme.textSecondary)
                    }.font(.system(size: 13)).padding(.horizontal, 4)
                    if filtered.isEmpty {
                        EmptyStateCard(icon: query.isEmpty ? "tray" : "magnifyingglass", title: vm.state.transactions.isEmpty ? "Nothing recorded yet" : "No matching transactions", message: vm.state.transactions.isEmpty ? "Add your first income, expense or transfer. Every entry will appear here." : "Try another search or change your filters.")
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(days, id: \.self) { day in
                                Text(day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.textTertiary)
                                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                                ForEach(filtered.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }) { TransactionRow(tx: $0) }
                            }
                        }
                    }
                }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 30)
            }.scrollDismissesKeyboard(.interactively)
        }
        .sheet(isPresented: $showAdd) { AddTransactionView().environmentObject(vm) }
        .onChange(of: vm.state.accounts) { accounts in if !accounts.contains(where: { $0.id == accountID }) { accountID = nil } }
    }
}

struct SearchField: View {
    @Binding var text: String
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.textTertiary)
            TextField("Search activity", text: $text).font(.system(size: 14)).foregroundStyle(Theme.textPrimary)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.textTertiary) }.accessibilityLabel("Clear search")
            }
        }.padding(.horizontal, 15).frame(height: 48).background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }
}
