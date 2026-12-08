import Foundation
import Combine

@MainActor
final class AppViewModel: ObservableObject {
    @Published private(set) var state: AppState
    @Published var selectedPeriod: Period = .month
    @Published var customRange = DateInterval(start: Calendar.current.startOfDay(for: Date()), end: Date())
    @Published var selectedAccountFilter: UUID?
    @Published var selectedTypeFilter: TxType?
    @Published var searchQuery = ""
    private let storage: AppStorageType

    init(storage: AppStorageType = UserDefaultsAppStorage()) {
        self.storage = storage
        state = storage.load() ?? .empty()
        storage.save(state)
    }

    enum Period: String, CaseIterable, Identifiable {
        case week, month, year, all, custom
        var id: String { rawValue }
        var title: String {
            switch self {
            case .week: return "7 days"
            case .month: return "Month"
            case .year: return "Year"
            case .all: return "All time"
            case .custom: return "Custom"
            }
        }
    }

    var activeDateInterval: DateInterval? {
        let cal = Calendar.current
        let now = Date()
        let end = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now))!
        switch selectedPeriod {
        case .week: return DateInterval(start: cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now))!, end: end)
        case .month: return DateInterval(start: cal.dateInterval(of: .month, for: now)!.start, end: end)
        case .year: return DateInterval(start: cal.dateInterval(of: .year, for: now)!.start, end: end)
        case .all: return DateInterval(start: min(state.transactions.map(\.date).min() ?? now, now), end: end)
        case .custom: return customRange
        }
    }

    var periodCaption: String {
        guard let interval = activeDateInterval else { return "All time" }
        let last = min(Date(), interval.end.addingTimeInterval(-1))
        return "\(interval.start.formatted(.dateTime.month(.abbreviated).day())) – \(last.formatted(.dateTime.month(.abbreviated).day()))"
    }

    func account(for id: UUID?) -> Account? { state.accounts.first { $0.id == id } }
    func category(for id: UUID?) -> Category? { state.categories.first { $0.id == id } }

    // Different currencies are never added together without an exchange rate.
    var totalBalance: Decimal {
        state.accounts.filter { $0.currencyCode == state.baseCurrencyCode }.reduce(0) { $0 + $1.balance }
    }
    var totalBalanceText: String { Fmt.money(totalBalance, code: state.baseCurrencyCode) }
    var hasOtherCurrencies: Bool { state.accounts.contains { $0.currencyCode != state.baseCurrencyCode } }

    func transactionsSortedDesc() -> [Transaction] { state.transactions.sorted { $0.date > $1.date } }

    func filteredTransactions() -> [Transaction] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return transactionsSortedDesc().filter { tx in
            (activeDateInterval.map { tx.date >= $0.start && tx.date < $0.end } ?? true)
            && (selectedAccountFilter == nil || tx.accountId == selectedAccountFilter || tx.toAccountId == selectedAccountFilter)
            && (selectedTypeFilter == nil || tx.type == selectedTypeFilter)
            && (q.isEmpty || [tx.note, account(for: tx.accountId)?.name ?? "", account(for: tx.toAccountId)?.name ?? "", category(for: tx.categoryId)?.name ?? ""].contains { $0.lowercased().contains(q) })
        }
    }

    func reportingTransactions(in interval: DateInterval? = nil) -> [Transaction] {
        state.transactions.filter { tx in
            tx.currencyCode == state.baseCurrencyCode && (interval.map { tx.date >= $0.start && tx.date < $0.end } ?? true)
        }
    }

    struct CashflowSummary: Equatable {
        var income: Decimal
        var expense: Decimal
        var net: Decimal { income - expense }
        var savingsRate: Decimal? { income > 0 ? net / income * 100 : nil }
    }
    func cashflow(in interval: DateInterval? = nil) -> CashflowSummary {
        let txs = reportingTransactions(in: interval)
        return .init(income: txs.filter { $0.type == .income }.reduce(0) { $0 + $1.amount },
                     expense: txs.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount })
    }
    var activeCashflow: CashflowSummary { cashflow(in: activeDateInterval) }
    var activeReportingTransactions: [Transaction] { reportingTransactions(in: activeDateInterval).filter { $0.type != .transfer } }

    struct DailyPoint: Identifiable {
        var id: Date { dayStart }
        let dayStart: Date
        let income: Decimal
        let expense: Decimal
        var net: Decimal { income - expense }
    }
    func dailyTrend(days: Int = 14) -> [DailyPoint] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let start = cal.date(byAdding: .day, value: -(max(1, days) - 1), to: today)!
        return trend(in: DateInterval(start: start, end: cal.date(byAdding: .day, value: 1, to: today)!))
    }
    func trend(in interval: DateInterval) -> [DailyPoint] {
        let cal = Calendar.current
        // Bound long histories to monthly points to keep charts responsive.
        let monthly = cal.dateComponents([.day], from: interval.start, to: interval.end).day ?? 0 > 90
        let component: Calendar.Component = monthly ? .month : .day
        let grouped = Dictionary(grouping: reportingTransactions(in: interval)) { tx in
            cal.dateInterval(of: component, for: tx.date)!.start
        }
        var day = cal.dateInterval(of: component, for: interval.start)!.start
        var points: [DailyPoint] = []
        while day < interval.end {
            let txs = grouped[day] ?? []
            points.append(.init(dayStart: day,
                                income: txs.filter { $0.type == .income }.reduce(0) { $0 + $1.amount },
                                expense: txs.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }))
            guard let next = cal.date(byAdding: component, value: 1, to: day), next > day else { break }
            day = next
        }
        return points
    }

    struct CategoryTotal: Identifiable {
        let id: String
        let name: String
        let symbol: String
        let colorHex: String
        let total: Decimal
    }
    func expenseBreakdownByCategory(in interval: DateInterval? = nil) -> [CategoryTotal] {
        let grouped = Dictionary(grouping: reportingTransactions(in: interval).filter { $0.type == .expense }) { tx in
            category(for: tx.categoryId)?.id.uuidString ?? "uncategorized"
        }
        return grouped.map { key, txs in
            let cat = category(for: txs.first?.categoryId)
            return CategoryTotal(id: key, name: cat?.name ?? "Uncategorized", symbol: cat?.symbol ?? "tag", colorHex: cat?.colorHex ?? "#90A4AE", total: txs.reduce(0) { $0 + $1.amount })
        }.sorted { $0.total == $1.total ? $0.name < $1.name : $0.total > $1.total }
    }
    var highestSpendingDay: (date: Date, amount: Decimal)? {
        let groups = Dictionary(grouping: activeReportingTransactions.filter { $0.type == .expense }) { Calendar.current.startOfDay(for: $0.date) }
        return groups.map { (date: $0.key, amount: $0.value.reduce(Decimal(0)) { $0 + $1.amount }) }
            .sorted { $0.amount == $1.amount ? $0.date > $1.date : $0.amount > $1.amount }.first
    }

    enum AppError: LocalizedError {
        case invalidAmount, accountNotFound, transferRequiresTwoAccounts, categoryRequired, currencyMismatch
        var errorDescription: String? {
            switch self {
            case .invalidAmount: return "Enter an amount greater than zero with up to 2 decimal places."
            case .accountNotFound: return "Choose an existing account."
            case .transferRequiresTwoAccounts: return "Choose two different accounts."
            case .categoryRequired: return "Choose a category matching this transaction type."
            case .currencyMismatch: return "Use accounts in the same currency. Currency conversion is not supported."
            }
        }
    }
    func parseAmount(from text: String) throws -> Decimal {
        let value = try parseBalance(from: text)
        guard value > 0 else { throw AppError.invalidAmount }
        return value
    }
    func parseBalance(from text: String) throws -> Decimal {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard raw.range(of: #"^-?[0-9]+(?:\.[0-9]{1,2})?$"#, options: .regularExpression) != nil,
              let amount = Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")), !amount.isNaN,
              abs(amount) <= Decimal(999_999_999_999) else { throw AppError.invalidAmount }
        return amount
    }
    private func validate(_ tx: Transaction) throws {
        guard tx.amount > 0, !tx.amount.isNaN else { throw AppError.invalidAmount }
        guard let source = account(for: tx.accountId) else { throw AppError.accountNotFound }
        guard source.currencyCode == tx.currencyCode else { throw AppError.currencyMismatch }
        if tx.type == .transfer {
            guard let destination = account(for: tx.toAccountId), destination.id != source.id else { throw AppError.transferRequiresTwoAccounts }
            guard destination.currencyCode == source.currencyCode else { throw AppError.currencyMismatch }
        } else {
            guard let cat = category(for: tx.categoryId), cat.isIncome == (tx.type == .income) else { throw AppError.categoryRequired }
        }
    }
    func addTransaction(type: TxType, amount: Decimal, date: Date, note: String, accountId: UUID, categoryId: UUID?, toAccountId: UUID? = nil, currencyCode: String? = nil) throws {
        let tx = Transaction(type: type, amount: amount, currencyCode: currencyCode ?? account(for: accountId)?.currencyCode ?? state.baseCurrencyCode, date: date, note: note.trimmingCharacters(in: .whitespacesAndNewlines), accountId: accountId, categoryId: type == .transfer ? nil : categoryId, toAccountId: type == .transfer ? toAccountId : nil)
        try validate(tx)
        state.transactions.append(tx)
        applyToBalances(for: tx, sign: 1)
        persist()
    }
    func updateTransaction(_ updated: Transaction) throws {
        guard let index = state.transactions.firstIndex(where: { $0.id == updated.id }) else { return }
        try validate(updated) // Validate before touching balances.
        applyToBalances(for: state.transactions[index], sign: -1)
        var tx = updated
        tx.note = tx.note.trimmingCharacters(in: .whitespacesAndNewlines)
        if tx.type == .transfer { tx.categoryId = nil } else { tx.toAccountId = nil }
        state.transactions[index] = tx
        applyToBalances(for: tx, sign: 1)
        persist()
    }
    func deleteTransaction(id: UUID) {
        guard let index = state.transactions.firstIndex(where: { $0.id == id }) else { return }
        applyToBalances(for: state.transactions[index], sign: -1)
        state.transactions.remove(at: index)
        persist()
    }
    func addAccount(name: String, type: AccountType, currencyCode: String, initialBalance: Decimal) {
        state.accounts.append(Account(name: name, type: type, currencyCode: currencyCode, balance: initialBalance))
        persist()
    }
    func updateAccount(_ account: Account) {
        guard let index = state.accounts.firstIndex(where: { $0.id == account.id }), state.accounts[index].currencyCode == account.currencyCode else { return }
        state.accounts[index] = account
        persist()
    }
    func deleteAccount(id: UUID) {
        let related = state.transactions.filter { $0.accountId == id || $0.toAccountId == id }
        for tx in related { applyToBalances(for: tx, sign: -1) }
        state.transactions.removeAll { $0.accountId == id || $0.toAccountId == id }
        state.accounts.removeAll { $0.id == id }
        if selectedAccountFilter == id { selectedAccountFilter = nil }
        ensureDefaultAccountIfNeeded()
        persist()
    }
    func addCategory(name: String, symbol: String, colorHex: String, isIncome: Bool) {
        state.categories.append(Category(name: name, symbol: symbol, colorHex: colorHex, isIncome: isIncome))
        persist()
    }
    func updateCategory(_ category: Category) {
        guard let index = state.categories.firstIndex(where: { $0.id == category.id }) else { return }
        state.categories[index] = category
        persist()
    }
    func deleteCategory(id: UUID) {
        for index in state.transactions.indices where state.transactions[index].categoryId == id { state.transactions[index].categoryId = nil }
        state.categories.removeAll { $0.id == id }
        persist()
    }
    func setStarterCategories(_ items: [StarterCategoryItem]) {
        // Never detach categories from existing transactions on an upgrade.
        guard state.transactions.isEmpty else { return }
        state.categories = items.map { Category(name: $0.name, symbol: $0.symbol, colorHex: $0.colorHex, isIncome: $0.isIncome) }
        persist()
    }
    func configureStartingCurrency(_ code: String) {
        if state.transactions.isEmpty {
            for index in state.accounts.indices where state.accounts[index].balance == 0 { state.accounts[index].currencyCode = code }
        }
        setBaseCurrency(code)
        ensureDefaultAccountIfNeeded()
    }
    func setBaseCurrency(_ code: String) { state.baseCurrencyCode = code; persist() }
    func ensureDefaultAccountIfNeeded() {
        if state.accounts.isEmpty {
            state.accounts = [Account(name: "Main account", type: .card, currencyCode: state.baseCurrencyCode, balance: 0)]
            persist()
        }
    }
    func resetAllData() {
        state = .empty(currency: state.baseCurrencyCode)
        selectedAccountFilter = nil
        selectedTypeFilter = nil
        searchQuery = ""
        persist()
    }
    func persist() { storage.save(state) }
    private func applyToBalances(for tx: Transaction, sign: Decimal) {
        func adjust(_ id: UUID?, _ delta: Decimal) {
            if let index = state.accounts.firstIndex(where: { $0.id == id }) { state.accounts[index].balance += delta * sign }
        }
        switch tx.type {
        case .expense: adjust(tx.accountId, -tx.amount)
        case .income: adjust(tx.accountId, tx.amount)
        case .transfer: adjust(tx.accountId, -tx.amount); adjust(tx.toAccountId, tx.amount)
        }
    }
}


extension AppViewModel {
    enum RunwayError: LocalizedError {
        case invalidPlan, invalidEvent, missingPlan, missingAccount
        var errorDescription: String? {
            switch self {
            case .invalidPlan: return "Choose at least one account in the plan currency, a date within the next 90 days, and non-negative reserve and daily spending amounts."
            case .invalidEvent: return "Enter a name and a positive amount. The date must be within your planning horizon."
            case .missingPlan: return "This plan or entry no longer exists."
            case .missingAccount: return "Choose an account included in this plan and a category matching the entry type."
            }
        }
    }
    var currentRunwayPlan: RunwayPlan? { state.runwayPlans.first { $0.currencyCode == state.baseCurrencyCode } }

    func saveRunwayPlan(_ plan: RunwayPlan, now: Date = Date()) throws {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let last = cal.date(byAdding: .day, value: 90, to: today)!
        let selected = Set(plan.accountIDs)
        guard !selected.isEmpty, selected.allSatisfy({ id in state.accounts.contains { $0.id == id && $0.currencyCode == plan.currencyCode } }),
              !plan.reserve.isNaN, !plan.dailySpending.isNaN, plan.reserve >= 0, plan.dailySpending >= 0,
              cal.startOfDay(for: plan.endDate) >= today, cal.startOfDay(for: plan.endDate) <= last else { throw RunwayError.invalidPlan }
        var value = plan
        value.accountIDs = Array(selected).sorted { $0.uuidString < $1.uuidString }
        if let index = state.runwayPlans.firstIndex(where: { $0.currencyCode == plan.currencyCode }) {
            value.id = state.runwayPlans[index].id
            value.events = state.runwayPlans[index].events
            state.runwayPlans[index] = value
        } else { value.events = []; state.runwayPlans.append(value) }
        persist()
    }
    func saveRunwayEvent(_ event: PlannedCashEvent, planID: UUID, now: Date = Date()) throws {
        guard let index = state.runwayPlans.firstIndex(where: { $0.id == planID }) else { throw RunwayError.missingPlan }
        let today = Calendar.current.startOfDay(for: now)
        let isExisting = state.runwayPlans[index].events.contains { $0.id == event.id }
        guard !event.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !event.amount.isNaN, event.amount > 0,
              Calendar.current.startOfDay(for: event.date) <= Calendar.current.startOfDay(for: state.runwayPlans[index].endDate),
              isExisting || Calendar.current.startOfDay(for: event.date) >= today else { throw RunwayError.invalidEvent }
        var value = event
        value.name = value.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let item = state.runwayPlans[index].events.firstIndex(where: { $0.id == event.id }) { state.runwayPlans[index].events[item] = value }
        else { state.runwayPlans[index].events.append(value) }
        persist()
    }
    func deleteRunwayEvent(_ eventID: UUID, planID: UUID) {
        guard let index = state.runwayPlans.firstIndex(where: { $0.id == planID }) else { return }
        state.runwayPlans[index].events.removeAll { $0.id == eventID }
        persist()
    }
    @discardableResult
    func recordRunwayEvent(_ eventID: UUID, planID: UUID, accountID: UUID, categoryID: UUID, amount: Decimal, date: Date = Date()) throws -> UUID {
        guard let index = state.runwayPlans.firstIndex(where: { $0.id == planID }),
              let event = state.runwayPlans[index].events.first(where: { $0.id == eventID }) else { throw RunwayError.missingPlan }
        let plan = state.runwayPlans[index]
        guard plan.accountIDs.contains(accountID), account(for: accountID)?.currencyCode == plan.currencyCode else { throw RunwayError.missingAccount }
        let tx = Transaction(type: event.kind == .income ? .income : .expense, amount: amount,
                             currencyCode: plan.currencyCode, date: date, note: event.name,
                             accountId: accountID, categoryId: categoryID)
        try validate(tx)
        // Record the actual entry and remove its projection in one persisted state change.
        state.transactions.append(tx)
        applyToBalances(for: tx, sign: 1)
        state.runwayPlans[index].events.removeAll { $0.id == eventID }
        persist()
        return tx.id
    }
    func removeRunwayPlan(_ id: UUID) { state.runwayPlans.removeAll { $0.id == id }; persist() }
}
