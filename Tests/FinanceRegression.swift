import Foundation

private final class MemoryStorage: AppStorageType {
    var value: AppState?
    init(_ value: AppState? = nil) { self.value = value }
    func load() -> AppState? { value }
    func save(_ state: AppState) { value = state }
    func reset() { value = nil }
}

@main
struct FinanceRegression {
    @MainActor
    static func main() throws {
        var checks = 0
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            precondition(condition(), message)
            checks += 1
        }
        func rejected(_ action: () throws -> Void) -> Bool {
            do { try action(); return false } catch { return true }
        }
        let storage = MemoryStorage()
        let vm = AppViewModel(storage: storage)
        check(vm.totalBalance == 0 && vm.state.transactions.isEmpty, "Fresh install must contain no sample money or transactions")
        check(!vm.state.accounts.isEmpty && !vm.state.categories.isEmpty, "Fresh install must be usable")
        let source = vm.state.accounts[0].id
        let expense = vm.state.categories.first { !$0.isIncome }!.id
        let income = vm.state.categories.first { $0.isIncome }!.id
        let parsedAmount = try vm.parseAmount(from: "19,99")
        check(parsedAmount == Decimal(string: "19.99")!, "Comma amounts must be exact")
        check(rejected { _ = try vm.parseAmount(from: "NaN") }, "NaN must be rejected")
        check(rejected { _ = try vm.parseAmount(from: "inf") }, "Infinity must be rejected")
        check(rejected { _ = try vm.parseAmount(from: "1.234") }, "Amounts must not silently round")
        check(rejected { _ = try vm.parseAmount(from: "0") }, "Zero expenses must be rejected")
        check(rejected { _ = try vm.parseAmount(from: "-10") }, "Negative expenses must be rejected")
        let parsedBalance = try vm.parseBalance(from: "-25.10")
        check(parsedBalance == Decimal(string: "-25.10")!, "Credit account balances can be negative")
        try vm.addTransaction(type: .income, amount: 1000, date: Date(), note: "Pay", accountId: source, categoryId: income)
        try vm.addTransaction(type: .expense, amount: 125, date: Date(), note: "Food", accountId: source, categoryId: expense)
        check(vm.totalBalance == 875, "Balances must follow actual entries")
        check(vm.activeCashflow == .init(income: 1000, expense: 125), "Cashflow must reflect entries")
        check(vm.activeCashflow.savingsRate == Decimal(string: "87.5")!, "Savings rate must be calculated")
        check(vm.expenseBreakdownByCategory().first?.total == 125, "Category totals must reflect entries")
        check(vm.highestSpendingDay?.amount == 125, "Highest day must reflect actual expenses")
        vm.addAccount(name: "Savings", type: .savings, currencyCode: "EUR", initialBalance: 0)
        let destination = vm.state.accounts[1].id
        try vm.addTransaction(type: .transfer, amount: 200, date: Date(), note: "Move", accountId: source, categoryId: nil, toAccountId: destination)
        check(vm.account(for: source)!.balance == 675 && vm.account(for: destination)!.balance == 200, "Transfers must update both accounts")
        check(vm.activeCashflow == .init(income: 1000, expense: 125), "Transfers must not inflate cashflow")
        let transfer = vm.state.transactions.last!
        vm.deleteTransaction(id: transfer.id)
        check(vm.account(for: source)!.balance == 875 && vm.account(for: destination)!.balance == 0, "Deleting a transfer must reverse it")
        let expenseTx = vm.state.transactions.first { $0.type == .expense }!
        var invalid = expenseTx
        invalid.accountId = UUID()
        let beforeInvalid = vm.state
        check(rejected { try vm.updateTransaction(invalid) }, "Invalid edits must fail")
        check(vm.state == beforeInvalid, "Rejected edits must not mutate balances or transactions")
        check(rejected { try vm.addTransaction(type: .expense, amount: 5, date: Date(), note: "", accountId: source, categoryId: income) }, "Income categories cannot be used for expenses")
        var updated = expenseTx
        updated.amount = 75
        try vm.updateTransaction(updated)
        check(vm.account(for: source)!.balance == 925, "Editing an expense must reverse its old amount")
        check(vm.expenseBreakdownByCategory().first?.total == 75, "Insights must update after edits")
        vm.addAccount(name: "USD account", type: .cash, currencyCode: "USD", initialBalance: 500)
        let usd = vm.state.accounts.last!.id
        try vm.addTransaction(type: .income, amount: 50, date: Date(), note: "USD income", accountId: usd, categoryId: income)
        check(vm.totalBalance == 925 && vm.cashflow().income == 1000, "Different currencies must not be added together")
        check(rejected { try vm.addTransaction(type: .transfer, amount: 10, date: Date(), note: "", accountId: source, categoryId: nil, toAccountId: usd) }, "Cross-currency transfers must be rejected")
        vm.setBaseCurrency("USD")
        check(vm.totalBalance == 550 && vm.cashflow().income == 50, "Reporting currency must select matching accounts and entries")
        check(vm.account(for: source)!.currencyCode == "EUR", "Reporting currency must not relabel old accounts")
        vm.setBaseCurrency("EUR")
        vm.deleteCategory(id: expense)
        check(vm.expenseBreakdownByCategory().first?.name == "Uncategorized" && vm.cashflow().expense == 75, "Deleting categories must not hide spending")
        try vm.addTransaction(type: .transfer, amount: 100, date: Date(), note: "", accountId: source, categoryId: nil, toAccountId: destination)
        vm.deleteAccount(id: destination)
        check(vm.account(for: source)!.balance == 925, "Deleting an account must reverse its transfers on remaining accounts")
        check(!vm.state.transactions.contains { $0.toAccountId == destination }, "Deleted account transactions must be removed")
        check(AppViewModel(storage: storage).state == vm.state, "Persisted data must survive reopening")
        let csv = FinanceExport.csv(state: vm.state)
        check(csv.contains("Amount,Currency") && csv.contains("Uncategorized"), "CSV must contain real history")
        let count = vm.state.categories.count
        vm.setStarterCategories([StarterCategoryItem(name: "Replacement", symbol: "tag", colorHex: "#FFFFFF", isIncome: false)])
        check(vm.state.categories.count == count, "Onboarding must not detach categories from existing history")
        vm.resetAllData()
        check(vm.totalBalance == 0 && vm.state.transactions.isEmpty, "Reset must remove all money and entries")
        check(!vm.state.accounts.isEmpty && !vm.state.categories.isEmpty, "Reset must leave an immediately usable app")
        check(vm.activeCashflow.savingsRate == nil && vm.highestSpendingDay == nil, "Empty insights must not invent values")
        vm.configureStartingCurrency("GBP")
        check(vm.state.accounts[0].currencyCode == "GBP" && vm.totalBalance == 0, "Onboarding must configure a zero-balance account in the chosen currency")
        vm.setStarterCategories([StarterCategoryItem(name: "Needs", symbol: "bag", colorHex: "#FFFFFF", isIncome: false)])
        check(vm.state.categories.map(\.name) == ["Needs"], "Onboarding preset must actually be saved")
        let suite = "OnyxRegression-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        check(ClientIdentifier.normalized("invalid-client-id") == nil, "Invalid stored client identifiers must be rejected")
        check(ClientIdentifier.normalized("00000000-0000-0000-0000-000000000000") == nil, "Empty UUID must be rejected")
        defaults.set("invalid-client-id", forKey: "generatedClientUUID")
        let generated = ClientIdentifier.generated(defaults: defaults)
        check(UUID(uuidString: generated) != nil, "Client identifier must be generated as a valid UUID")
        check(ClientIdentifier.generated(defaults: defaults) == generated, "Generated client identifier must remain stable")
        defaults.removeObject(forKey: "generatedClientUUID")
        check(ClientIdentifier.generated(defaults: defaults) != generated, "New installs must not share a hardcoded identifier")
        let persisted = UserDefaultsAppStorage(defaults: defaults)
        persisted.save(vm.state)
        check(persisted.load() == vm.state, "Financial state must survive JSON encoding and UserDefaults storage")
        checks += try RunwayRegression.run()
        print("PASS: \(checks) finance regression checks")
    }
}
