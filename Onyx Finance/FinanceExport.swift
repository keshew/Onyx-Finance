import Foundation

enum FinanceExport {
    static func csv(state: AppState) -> String {
        func cell(_ value: String) -> String {
            // Avoid spreadsheet formulas being executed from user-entered names or notes.
            let safe = ["=", "+", "-", "@", "\t", "\r", "\n"].contains(where: { value.hasPrefix($0) }) ? "'" + value : value
            return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let formatter = ISO8601DateFormatter()
        let header = "Date,Type,Amount,Currency,Account,To account,Category,Note"
        let rows = state.transactions.sorted { $0.date > $1.date }.map { tx in
            let source = state.accounts.first { $0.id == tx.accountId }?.name ?? ""
            let destination = state.accounts.first { $0.id == tx.toAccountId }?.name ?? ""
            let category = state.categories.first { $0.id == tx.categoryId }?.name ?? (tx.type == .transfer ? "" : "Uncategorized")
            return [cell(formatter.string(from: tx.date)), cell(tx.type.rawValue), NSDecimalNumber(decimal: tx.amount).stringValue, cell(tx.currencyCode), cell(source), cell(destination), cell(category), cell(tx.note)].joined(separator: ",")
        }
        return ([header] + rows).joined(separator: "\r\n") + "\r\n"
    }
}
