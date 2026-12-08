import SwiftUI

struct TransactionRow: View {
    @EnvironmentObject var vm: AppViewModel
    let tx: Transaction
    @State private var showEdit = false
    @State private var showDelete = false

    var body: some View {
        Button { showEdit = true } label: {
            HStack(spacing: 13) {
                SubtleIcon(symbol: tx.type == .transfer ? "arrow.left.arrow.right" : vm.category(for: tx.categoryId)?.symbol ?? "tag", hex: tx.type == .transfer ? "#8EABFF" : vm.category(for: tx.categoryId)?.colorHex ?? "#90A4AE")
                VStack(alignment: .leading, spacing: 5) {
                    Text(tx.note.isEmpty ? (tx.type == .transfer ? "Transfer" : vm.category(for: tx.categoryId)?.name ?? "Uncategorized") : tx.note)
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.textPrimary).lineLimit(1)
                    Text(accountLabel).font(.system(size: 11)).foregroundStyle(Theme.textTertiary).lineLimit(1)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 5) {
                    Text("\(tx.type == .expense ? "−" : tx.type == .income ? "+" : "")\(Fmt.money(tx.amount, code: tx.currencyCode))")
                        .font(.system(size: 14, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(tx.type == .income ? Theme.mint : Theme.textPrimary)
                    Text(tx.date.formatted(.dateTime.month(.abbreviated).day())).font(.system(size: 10)).foregroundStyle(Theme.textTertiary)
                }
            }.padding(16).background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(OnyxButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Edit transaction")
        .contextMenu {
            Button { showEdit = true } label: { Label("Edit", systemImage: "pencil") }
            Button(role: .destructive) { showDelete = true } label: { Label("Delete", systemImage: "trash") }
        }
        .sheet(isPresented: $showEdit) { AddTransactionView(transaction: tx).environmentObject(vm) }
        .alert("Delete transaction?", isPresented: $showDelete) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) { vm.deleteTransaction(id: tx.id); Haptics.lightImpact() }
        } message: { Text("The account balance and insights will be updated. This cannot be undone.") }
    }
    private var accountLabel: String {
        let source = vm.account(for: tx.accountId)?.name ?? "Account"
        if tx.type == .transfer { return "\(source) → \(vm.account(for: tx.toAccountId)?.name ?? "Account")" }
        return source
    }
}
