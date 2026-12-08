import SwiftUI

struct AccountsView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Account?
    @State private var adding = false
    @State private var deleting: Account?
    var body: some View {
        NavigationStack {
            ZStack {
                PremiumBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        Text("Set the balances you actually have. Each account keeps its own currency.")
                            .font(.system(size: 14)).foregroundStyle(Theme.textSecondary).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 8)
                        ForEach(vm.state.accounts) { account in
                            Button { editing = account } label: {
                                GlassCard {
                                    HStack(spacing: 13) {
                                        SubtleIcon(symbol: account.type == .cash ? "banknote" : "creditcard", hex: "#B9F36B")
                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(account.name).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                                            Text("\(account.type.rawValue.capitalized) · \(account.currencyCode)").font(.system(size: 12)).foregroundStyle(Theme.textSecondary)
                                        }
                                        Spacer()
                                        Text(Fmt.money(account.balance, code: account.currencyCode)).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.accent).minimumScaleFactor(0.5).lineLimit(1)
                                    }
                                }
                            }.buttonStyle(OnyxButtonStyle())
                                .contextMenu { Button(role: .destructive) { deleting = account } label: { Label("Delete account", systemImage: "trash") } }
                        }
                        PrimaryButton(title: "Add account", icon: "plus") { adding = true }
                    }.padding(20)
                }
            }
            .navigationTitle("Accounts").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.tint(Theme.accent) } }
        }.preferredColorScheme(.dark)
            .sheet(isPresented: $adding) { AccountEditor().environmentObject(vm) }
            .sheet(item: $editing) { AccountEditor(account: $0).environmentObject(vm) }
            .alert("Delete account?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                Button("Cancel", role: .cancel) { deleting = nil }
                Button("Delete", role: .destructive) { if let deleting { vm.deleteAccount(id: deleting.id) }; deleting = nil }
            } message: { Text("Related transactions will also be deleted. Transfers will be reversed on the other accounts. This cannot be undone.") }
    }
}

private struct AccountEditor: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let account: Account?
    @State private var name: String
    @State private var type: AccountType
    @State private var currency: String
    @State private var balance: String
    @State private var error: String?
    init(account: Account? = nil) {
        self.account = account
        _name = State(initialValue: account?.name ?? "")
        _type = State(initialValue: account?.type ?? .card)
        _currency = State(initialValue: account?.currencyCode ?? "EUR")
        _balance = State(initialValue: account.map { NSDecimalNumber(decimal: $0.balance).stringValue } ?? "0")
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Account") {
                    TextField("Name", text: $name)
                    Picker("Type", selection: $type) { ForEach(AccountType.allCases) { Text($0.rawValue.capitalized).tag($0) } }
                    Picker("Currency", selection: $currency) { ForEach(AppLinks.currencies, id: \.self) { Text($0).tag($0) } }.disabled(account != nil)
                }
                Section {
                    TextField("Balance", text: $balance).keyboardType(.numbersAndPunctuation)
                } header: { Text(account == nil ? "Opening balance" : "Current balance") }
                footer: { Text("Changing this balance is an adjustment, not an income or expense. Existing transactions stay unchanged.") }
            }.scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle(account == nil ? "New account" : "Edit account").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
                }
        }.tint(Theme.accent).preferredColorScheme(.dark)
            .onAppear { if account == nil { currency = vm.state.baseCurrencyCode } }
            .alert("Cannot save account", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
    }
    private func save() {
        do {
            let value = try vm.parseBalance(from: balance)
            let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if var account { account.name = clean; account.type = type; account.balance = value; vm.updateAccount(account) }
            else { vm.addAccount(name: clean, type: type, currencyCode: currency, initialBalance: value) }
            Haptics.success(); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
