import Foundation

enum TxType: String, Codable, CaseIterable, Identifiable {
    case expense, income, transfer
    var id: String { rawValue }
}

enum AccountType: String, Codable, CaseIterable, Identifiable {
    case cash, card, savings, credit
    var id: String { rawValue }
}

struct Account: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var type: AccountType
    var currencyCode: String
    var balance: Decimal
}

struct Category: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    /// Asset name (SF Symbol name) – keep it simple for iOS16
    var symbol: String
    /// Stored as hex like "#7C5CFF"
    var colorHex: String
    var isIncome: Bool
}

struct Transaction: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var type: TxType
    var amount: Decimal
    var currencyCode: String
    var date: Date
    var note: String

    var accountId: UUID
    var categoryId: UUID?

    // For transfers (optional)
    var toAccountId: UUID?
}

struct AppState: Codable, Equatable {
    var accounts: [Account]
    var categories: [Category]
    var transactions: [Transaction]

    var baseCurrencyCode: String
    var runwayPlans: [RunwayPlan] = []

    static func empty(currency: String = "EUR") -> AppState {
        AppState(
            accounts: [Account(name: "Main account", type: .card, currencyCode: currency, balance: 0)],
            categories: defaultCategories,
            transactions: [],
            baseCurrencyCode: currency
        )
    }

    static var defaultCategories: [Category] {
        [
            .init(name: "Groceries", symbol: "cart.fill", colorHex: "#B9F36B", isIncome: false),
            .init(name: "Dining", symbol: "fork.knife", colorHex: "#F4C887", isIncome: false),
            .init(name: "Transport", symbol: "car.fill", colorHex: "#8EABFF", isIncome: false),
            .init(name: "Bills", symbol: "bolt.fill", colorHex: "#B6A1F1", isIncome: false),
            .init(name: "Other", symbol: "ellipsis", colorHex: "#90A4AE", isIncome: false),
            .init(name: "Salary", symbol: "briefcase.fill", colorHex: "#7CDCC8", isIncome: true),
            .init(name: "Other income", symbol: "plus.circle.fill", colorHex: "#8EABFF", isIncome: true)
        ]
    }
}

struct StarterCategoryPreset: Identifiable {
    let id = UUID()
    let title: String
    let items: [StarterCategoryItem]
}

struct StarterCategoryItem: Identifiable {
    let id = UUID()
    let name: String
    let symbol: String
    let colorHex: String
    let isIncome: Bool
}

// Older installations have no runwayPlans key. Preserve every existing account and transaction.
extension AppState {
    enum CodingKeys: String, CodingKey {
        case accounts, categories, transactions, baseCurrencyCode, runwayPlans
    }
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        accounts = try values.decode([Account].self, forKey: .accounts)
        categories = try values.decode([Category].self, forKey: .categories)
        transactions = try values.decode([Transaction].self, forKey: .transactions)
        baseCurrencyCode = try values.decode(String.self, forKey: .baseCurrencyCode)
        runwayPlans = try values.decodeIfPresent([RunwayPlan].self, forKey: .runwayPlans) ?? []
    }
}
