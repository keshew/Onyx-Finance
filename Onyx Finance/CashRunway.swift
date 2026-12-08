import Foundation

struct PlannedCashEvent: Identifiable, Codable, Equatable {
    enum Kind: String, Codable, CaseIterable {
        case expense, income
        var title: String { self == .income ? "Expected income" : "Planned expense" }
    }
    var id = UUID()
    var name: String
    var kind: Kind
    var amount: Decimal
    var date: Date
}

struct RunwayPlan: Identifiable, Codable, Equatable {
    var id = UUID()
    var currencyCode: String
    var accountIDs: [UUID]
    var endDate: Date
    var reserve: Decimal
    var dailySpending: Decimal
    var events: [PlannedCashEvent] = []
}

struct RunwayScenario: Equatable {
    var purchaseAmount: Decimal = 0
    var purchaseDate: Date = Date()
    var incomeDelayDays = 0
    var excludeExpectedIncome = false
    var isActive: Bool { purchaseAmount > 0 || incomeDelayDays > 0 || excludeExpectedIncome }
}

struct RunwayDay: Identifiable {
    var id: Date { date }
    let date: Date
    let opening: Decimal
    let income: Decimal
    let expenses: Decimal
    let dailySpending: Decimal
    let closing: Decimal
    let lowest: Decimal
}

struct RunwayProjection {
    let currencyCode: String
    let openingBalance: Decimal
    let reserve: Decimal
    let days: [RunwayDay]
    let dailyCapacity: Decimal
    let missingAccountCount: Int
    var endingBalance: Decimal { days.last?.closing ?? openingBalance }
    var lowestBalance: Decimal { min(openingBalance, days.map(\.lowest).min() ?? openingBalance) }
    var firstReserveBreach: RunwayDay? { days.first { $0.lowest < reserve } }
    var firstNegativeDay: RunwayDay? { days.first { $0.lowest < 0 } }
    var reserveShortfall: Decimal { max(0, reserve - lowestBalance) }
    var purchaseHeadroom: Decimal { max(0, lowestBalance - reserve) }
    var plannedIncome: Decimal { days.reduce(0) { $0 + $1.income } }
    var plannedExpenses: Decimal { days.reduce(0) { $0 + $1.expenses } }
}

/// A deterministic cash calendar. Expected income becomes available after that day's expenses.
/// No transaction, account balance or plan is changed by a projection or a scenario.
enum RunwayCalculator {
    static func project(plan: RunwayPlan, accounts: [Account], scenario: RunwayScenario = .init(), now: Date = Date(), calendar: Calendar = .current) -> RunwayProjection {
        let today = calendar.startOfDay(for: now)
        let limit = calendar.date(byAdding: .day, value: 90, to: today)!
        let end = max(today, min(calendar.startOfDay(for: plan.endDate), limit))
        let selected = Set(plan.accountIDs)
        let included = accounts.filter { selected.contains($0.id) && $0.currencyCode == plan.currencyCode }
        let missing = selected.subtracting(Set(included.map(\.id))).count
        let opening = included.reduce(Decimal(0)) { $0 + $1.balance }
        let reserve = max(0, plan.reserve)
        let daily = max(0, plan.dailySpending)
        var incomes: [Date: Decimal] = [:]
        var expenses: [Date: Decimal] = [:]
        for event in plan.events where event.amount > 0 && !event.amount.isNaN {
            let scheduled = calendar.startOfDay(for: event.date)
            let delayed = event.kind == .income ? calendar.date(byAdding: .day, value: min(30, max(0, scenario.incomeDelayDays)), to: scheduled)! : scheduled
            // Overdue entries remain obligations today until explicitly recorded or removed.
            let due = max(today, delayed)
            guard due <= end else { continue }
            if event.kind == .income {
                if !scenario.excludeExpectedIncome { incomes[due, default: 0] += event.amount }
            }
            else { expenses[due, default: 0] += event.amount }
        }
        if scenario.purchaseAmount > 0, !scenario.purchaseAmount.isNaN {
            let purchaseDay = max(today, calendar.startOfDay(for: scenario.purchaseDate))
            if purchaseDay <= end { expenses[purchaseDay, default: 0] += scenario.purchaseAmount }
        }
        var balance = opening
        var balanceWithoutDaily = opening
        var capacity: Decimal?
        var date = today
        var days: [RunwayDay] = []
        while date <= end {
            let income = incomes[date, default: 0]
            let expense = expenses[date, default: 0]
            let elapsed = Decimal(days.count + 1)
            balanceWithoutDaily -= expense
            let allowed = (balanceWithoutDaily - reserve) / elapsed
            capacity = min(capacity ?? allowed, allowed)
            let beforeIncome = balance - expense - daily
            let closing = beforeIncome + income
            days.append(RunwayDay(date: date, opening: balance, income: income, expenses: expense,
                                  dailySpending: daily, closing: closing, lowest: min(balance, beforeIncome, closing)))
            balance = closing
            balanceWithoutDaily += income
            date = calendar.date(byAdding: .day, value: 1, to: date)!
        }
        var rawCapacity = max(0, capacity ?? 0)
        var roundedCapacity = Decimal()
        NSDecimalRound(&roundedCapacity, &rawCapacity, 2, .down)
        return RunwayProjection(currencyCode: plan.currencyCode, openingBalance: opening, reserve: reserve,
                                days: days, dailyCapacity: roundedCapacity, missingAccountCount: missing)
    }
}


struct RunwayStressCase: Identifiable {
    let id: String
    let title: String
    let scenario: RunwayScenario
    let projection: RunwayProjection
}

struct PurchaseWindowResult {
    let amount: Decimal
    let onTimeDate: Date?
    let stressedDate: Date?
    let delayDays: Int
    let baselineAlreadyBelowReserve: Bool
}

extension RunwayCalculator {
    static func stressCases(plan: RunwayPlan, accounts: [Account], now: Date = Date(), calendar: Calendar = .current) -> [RunwayStressCase] {
        let variants: [(String, String, RunwayScenario)] = [
            ("on-time", "Income on time", RunwayScenario()),
            ("delay-3", "Income 3 days late", RunwayScenario(incomeDelayDays: 3)),
            ("delay-7", "Income 7 days late", RunwayScenario(incomeDelayDays: 7)),
            ("cash-only", "No expected income", RunwayScenario(excludeExpectedIncome: true))
        ]
        return variants.map { id, title, scenario in
            RunwayStressCase(id: id, title: title, scenario: scenario,
                             projection: project(plan: plan, accounts: accounts, scenario: scenario, now: now, calendar: calendar))
        }
    }

    static func purchaseWindow(amount: Decimal, delayDays: Int, plan: RunwayPlan, accounts: [Account], now: Date = Date(), calendar: Calendar = .current) -> PurchaseWindowResult {
        let baseline = project(plan: plan, accounts: accounts, now: now, calendar: calendar)
        func firstDate(delay: Int) -> Date? {
            guard amount > 0, !amount.isNaN else { return nil }
            for day in baseline.days {
                let scenario = RunwayScenario(purchaseAmount: amount, purchaseDate: day.date, incomeDelayDays: delay)
                let candidate = project(plan: plan, accounts: accounts, scenario: scenario, now: now, calendar: calendar)
                if candidate.firstReserveBreach == nil && candidate.missingAccountCount == 0 { return day.date }
            }
            return nil
        }
        let delay = min(30, max(0, delayDays))
        return PurchaseWindowResult(amount: amount, onTimeDate: firstDate(delay: 0), stressedDate: firstDate(delay: delay),
                                    delayDays: delay, baselineAlreadyBelowReserve: baseline.firstReserveBreach != nil)
    }

    static func report(plan: RunwayPlan, accounts: [Account], now: Date = Date()) -> String {
        let cases = stressCases(plan: plan, accounts: accounts, now: now)
        func money(_ amount: Decimal) -> String { Fmt.money(amount, code: plan.currencyCode) }
        let lines = cases.map { item in
            let risk = item.projection.firstReserveBreach.map { "below reserve on " + Fmt.day($0.date) } ?? "reserve holds"
            return "\(item.title): daily capacity \(money(item.projection.dailyCapacity)); ending balance \(money(item.projection.endingBalance)); \(risk); reserve gap \(money(item.projection.reserveShortfall))."
        }
        return (["Onyx Finance — cash stress test", "Created: " + now.formatted(date: .abbreviated, time: .shortened),
                 "Through: " + Fmt.day(plan.endDate), "Currency: " + plan.currencyCode,
                 "Protected reserve: " + money(plan.reserve), "Daily spending: " + money(plan.dailySpending)] + lines +
                ["Assumptions: only selected accounts; expenses and daily spending before expected income on the same day. Overdue entries count today. No expected income means every pending income is excluded. No account or recorded transaction is changed by a stress test."]).joined(separator: "\n")
    }
}
