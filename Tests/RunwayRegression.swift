import Foundation

@MainActor
enum RunwayRegression {
    static func run() throws -> Int {
        var checks = 0
        func check(_ value: @autoclosure () -> Bool, _ message: String) {
            precondition(value(), message); checks += 1
        }
        func rejected(_ action: () throws -> Void) -> Bool {
            do { try action(); return false } catch { return true }
        }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 8, hour: 12))!
        let today = cal.startOfDay(for: now)
        func day(_ offset: Int) -> Date { cal.date(byAdding: .day, value: offset, to: today)! }
        let account = Account(name: "Cash", type: .cash, currencyCode: "EUR", balance: 1000)
        var plan = RunwayPlan(currencyCode: "EUR", accountIDs: [account.id], endDate: day(9), reserve: 100, dailySpending: 20)
        let base = RunwayCalculator.project(plan: plan, accounts: [account], now: now, calendar: cal)
        check(base.days.count == 10, "Horizon includes today and its ending date")
        check(base.endingBalance == 800, "Daily spending must be deducted on every day")
        check(base.dailyCapacity == 90, "Daily capacity must preserve the entire reserve")
        check(base.firstReserveBreach == nil && base.purchaseHeadroom == 700, "Remaining purchase room must protect future spending")
        let expensive = RunwayCalculator.project(plan: plan, accounts: [account], scenario: .init(purchaseAmount: 701, purchaseDate: day(0)), now: now, calendar: cal)
        check(expensive.endingBalance == 99 && expensive.reserveShortfall == 1, "A purchase must not hide a small reserve breach")
        check(expensive.firstReserveBreach?.date == day(9), "First reserve gap must be dated correctly")
        check(expensive.dailyCapacity == Decimal(string: "19.9")!, "Scenario daily capacity must include its purchase")
        plan.events = [PlannedCashEvent(name: "Rent", kind: .expense, amount: 300, date: day(2)), PlannedCashEvent(name: "Invoice", kind: .income, amount: 500, date: day(5))]
        let scheduled = RunwayCalculator.project(plan: plan, accounts: [account], now: now, calendar: cal)
        check(scheduled.endingBalance == 1000, "Planned income and expense must follow their dates")
        check(scheduled.lowestBalance == 580, "Intraday trough must include spending before expected income")
        check(scheduled.dailyCapacity == 100, "Capacity must be constrained by the cash before payday, not just the final total")
        let stress = RunwayCalculator.stressCases(plan: plan, accounts: [account], now: now, calendar: cal)
        check(stress.count == 4 && stress.last?.projection.plannedIncome == 0, "Cash-only stress must exclude every expected income")
        check(stress.last?.projection.endingBalance == 500, "Cash-only stress must retain all planned costs")
        var intraday = RunwayPlan(currencyCode: "EUR", accountIDs: [account.id], endDate: day(0), reserve: 0, dailySpending: 0)
        var small = account; small.balance = 200
        intraday.events = [PlannedCashEvent(name: "Bill", kind: .expense, amount: 400, date: day(0)), PlannedCashEvent(name: "Pay", kind: .income, amount: 300, date: day(0))]
        let sameDay = RunwayCalculator.project(plan: intraday, accounts: [small], now: now, calendar: cal)
        check(sameDay.endingBalance == 100 && sameDay.firstNegativeDay?.date == today, "Positive day-end balance must not conceal a shortage before income arrives")
        check(sameDay.reserveShortfall == 200 && sameDay.dailyCapacity == 0, "Intraday shortage must be quantified")
        intraday.events[0].date = day(-5); intraday.events[1].date = day(-2)
        let overdue = RunwayCalculator.project(plan: intraday, accounts: [small], now: now, calendar: cal)
        check(overdue.plannedExpenses == 400 && overdue.plannedIncome == 300, "Overdue entries must remain counted today")
        var beyond = plan; beyond.events = [PlannedCashEvent(name: "Later", kind: .income, amount: 500, date: day(10))]
        check(RunwayCalculator.project(plan: beyond, accounts: [account], now: now, calendar: cal).plannedIncome == 0, "Events outside the horizon must be excluded")
        beyond.events[0].date = day(9)
        let delayed = RunwayCalculator.project(plan: beyond, accounts: [account], scenario: .init(incomeDelayDays: 2), now: now, calendar: cal)
        check(delayed.plannedIncome == 0 && delayed.endingBalance == 800, "An income delayed beyond the horizon must not fund current spending")
        let usd = Account(name: "Dollar", type: .cash, currencyCode: "USD", balance: 90000)
        var mixed = plan; mixed.accountIDs = [account.id, account.id, usd.id]
        let currencies = RunwayCalculator.project(plan: mixed, accounts: [account, usd], now: now, calendar: cal)
        check(currencies.openingBalance == 1000 && currencies.missingAccountCount == 1, "Account selection must not double count or mix currencies")
        var pennies = account; pennies.balance = 1
        let thirds = RunwayPlan(currencyCode: "EUR", accountIDs: [pennies.id], endDate: day(2), reserve: 0, dailySpending: 0)
        check(RunwayCalculator.project(plan: thirds, accounts: [pennies], now: now, calendar: cal).dailyCapacity == Decimal(string: "0.33")!, "Daily capacity must round down to cents")
        var long = plan; long.endDate = day(10000)
        check(RunwayCalculator.project(plan: long, accounts: [account], now: now, calendar: cal).days.count == 91, "A corrupt horizon must not create an unbounded forecast")
        long.endDate = day(-1)
        check(RunwayCalculator.project(plan: long, accounts: [account], now: now, calendar: cal).days.count == 1, "An expired plan must remain readable")
        var ny = Calendar(identifier: .gregorian); ny.timeZone = TimeZone(identifier: "America/New_York")!
        let spring = ny.date(from: DateComponents(year: 2027, month: 3, day: 13, hour: 12))!
        var dst = plan; dst.endDate = ny.date(byAdding: .day, value: 3, to: spring)!; dst.events = []; dst.dailySpending = 10
        let daylight = RunwayCalculator.project(plan: dst, accounts: [account], now: spring, calendar: ny)
        check(daylight.days.count == 4 && daylight.endingBalance == 960, "DST must not skip or duplicate daily spending")
        check(daylight.days[2].date.timeIntervalSince(daylight.days[1].date) == 23 * 60 * 60, "Daily iteration must follow the calendar across DST")
        var purchasePlan = plan; purchasePlan.dailySpending = 0; purchasePlan.events = [PlannedCashEvent(name: "Pay", kind: .income, amount: 1000, date: day(2))]
        var purchaseAccount = account; purchaseAccount.balance = 100
        let planData = try JSONEncoder().encode(purchasePlan)
        let window = RunwayCalculator.purchaseWindow(amount: 500, delayDays: 2, plan: purchasePlan, accounts: [purchaseAccount], now: now, calendar: cal)
        check(window.onTimeDate == day(3), "A purchase must wait until expected income is actually available")
        check(window.stressedDate == day(5), "Delayed income must shift the earliest feasible purchase day")
        let unchangedPlanData = try JSONEncoder().encode(purchasePlan)
        check(unchangedPlanData == planData, "Stress tests must not mutate the plan")
        purchasePlan.events.append(PlannedCashEvent(name: "Later bill", kind: .expense, amount: 900, date: day(8)))
        let blocked = RunwayCalculator.purchaseWindow(amount: 500, delayDays: 2, plan: purchasePlan, accounts: [purchaseAccount], now: now, calendar: cal)
        check(blocked.onTimeDate == nil && blocked.stressedDate == nil, "A purchase date must preserve reserve through later bills too")
        check(RunwayCalculator.purchaseWindow(amount: 0, delayDays: 7, plan: plan, accounts: [account], now: now, calendar: cal).onTimeDate == nil, "Invalid purchases must not produce feasible dates")
        var legacy = AppState.empty(); legacy.accounts[0].balance = 321
        let encoded = try JSONEncoder().encode(legacy)
        var object = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
        object.removeValue(forKey: "runwayPlans")
        let migrated = try JSONDecoder().decode(AppState.self, from: JSONSerialization.data(withJSONObject: object))
        check(migrated.accounts == legacy.accounts && migrated.runwayPlans.isEmpty, "Old financial data must decode without the new plan key")
        let suite = "OnyxRunwayTest-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let storage = UserDefaultsAppStorage(defaults: defaults)
        let vm = AppViewModel(storage: storage)
        var funded = vm.state.accounts[0]; funded.balance = 1000; vm.updateAccount(funded)
        let expenseCat = vm.state.categories.first { !$0.isIncome }!.id
        let incomeCat = vm.state.categories.first { $0.isIncome }!.id
        var saved = RunwayPlan(currencyCode: "EUR", accountIDs: [funded.id, funded.id], endDate: day(9), reserve: 100, dailySpending: 0)
        try vm.saveRunwayPlan(saved, now: now)
        saved = vm.currentRunwayPlan!
        check(saved.accountIDs.count == 1, "Saved plans must deduplicate accounts")
        let event = PlannedCashEvent(name: "Rent", kind: .expense, amount: 300, date: day(1))
        try vm.saveRunwayEvent(event, planID: saved.id, now: now)
        let forecastBeforeRecord = RunwayCalculator.project(plan: vm.currentRunwayPlan!, accounts: vm.state.accounts, now: now, calendar: cal)
        let before = vm.state
        check(rejected { try vm.recordRunwayEvent(event.id, planID: saved.id, accountID: funded.id, categoryID: incomeCat, amount: 300, date: now) }, "Recording with the wrong category must fail")
        check(vm.state == before, "A failed record must not remove the planned entry or change balances")
        let txID = try vm.recordRunwayEvent(event.id, planID: saved.id, accountID: funded.id, categoryID: expenseCat, amount: 300, date: now)
        check(vm.state.transactions.first?.id == txID && vm.totalBalance == 700, "Recording an event must create an actual transaction and update its account")
        check(vm.currentRunwayPlan!.events.isEmpty, "Recorded events must be removed from expected cash flow")
        let forecastAfterRecord = RunwayCalculator.project(plan: vm.currentRunwayPlan!, accounts: vm.state.accounts, now: now, calendar: cal)
        check(forecastBeforeRecord.endingBalance == forecastAfterRecord.endingBalance, "Recording an event must not count its amount twice")
        check(rejected { try vm.recordRunwayEvent(event.id, planID: saved.id, accountID: funded.id, categoryID: expenseCat, amount: 300, date: now) }, "Recording the same event twice must fail")
        var invalid = saved; invalid.reserve = -1
        check(rejected { try vm.saveRunwayPlan(invalid, now: now) }, "Negative reserves must be rejected")
        invalid = saved; invalid.accountIDs = [UUID()]
        check(rejected { try vm.saveRunwayPlan(invalid, now: now) }, "Missing accounts must not be accepted silently")
        invalid = saved; invalid.endDate = day(91)
        check(rejected { try vm.saveRunwayPlan(invalid, now: now) }, "Saved horizons must be limited to 90 days ahead")
        var invalidEvent = event; invalidEvent.id = UUID(); invalidEvent.date = day(-2)
        check(rejected { try vm.saveRunwayEvent(invalidEvent, planID: saved.id, now: now) }, "New expected entries must not be silently backdated")
        try vm.saveRunwayEvent(event, planID: saved.id, now: now)
        var edit = saved; edit.reserve = 50
        try vm.saveRunwayPlan(edit, now: now)
        check(vm.currentRunwayPlan?.events.count == 1 && vm.currentRunwayPlan?.reserve == 50, "Editing plan settings must preserve pending entries")
        check(AppViewModel(storage: storage).state == vm.state, "Plans and expected entries must survive reopening")
        vm.setBaseCurrency("USD")
        check(vm.currentRunwayPlan == nil, "A plan in another currency must not be shown as the current plan")
        vm.setBaseCurrency("EUR")
        check(vm.currentRunwayPlan?.events.count == 1, "Switching currencies must retain the original plan")
        vm.resetAllData()
        check(vm.state.runwayPlans.isEmpty && vm.totalBalance == 0, "Financial reset must clear cash plans as well as balances")
        return checks
    }
}
