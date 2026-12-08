import SwiftUI

struct RunwayPlanEditor: View {
    @EnvironmentObject private var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let plan: RunwayPlan?
    @State private var selected: Set<UUID> = []
    @State private var end = Calendar.current.date(byAdding: .day, value: 14, to: Date())!
    @State private var reserve = "0"
    @State private var daily = "0"
    @State private var loaded = false
    @State private var error: String?
    private var accounts: [Account] { vm.state.accounts.filter { $0.currencyCode == vm.state.baseCurrencyCode } }
    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var lastDay: Date { Calendar.current.date(byAdding: .day, value: 90, to: today)! }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(vm.state.baseCurrencyCode).foregroundStyle(Theme.accent)
                    ForEach(accounts) { account in
                        Button {
                            if selected.contains(account.id) { selected.remove(account.id) } else { selected.insert(account.id) }
                        } label: {
                            HStack {
                                Image(systemName: selected.contains(account.id) ? "checkmark.circle.fill" : "circle").foregroundStyle(Theme.accent)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(account.name).foregroundStyle(Theme.textPrimary)
                                    Text(Fmt.money(account.balance, code: account.currencyCode)).font(.caption).foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                            }.frame(minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityAddTraits(selected.contains(account.id) ? .isSelected : [])
                    }
                    if accounts.isEmpty { Text("Add an account in this currency in Settings → Accounts.").font(.footnote) }
                } header: { Text("Accounts to include") }
                footer: { Text("Only these balances fund the plan. Include savings or credit accounts only if you intend to use them. Change reporting currency in Settings to create a separate plan in another currency.") }
                Section("Planning horizon") {
                    DatePicker("Plan through", selection: $end, in: today...lastDay, displayedComponents: .date)
                }
                Section {
                    TextField("Protected reserve", text: $reserve).keyboardType(.decimalPad).accessibilityIdentifier("plan.reserve")
                } header: { Text("Protected reserve · \(vm.state.baseCurrencyCode)") }
                footer: { Text("The amount you want to keep untouched on every day, not only at the end.") }
                Section {
                    TextField("Daily spending", text: $daily).keyboardType(.decimalPad).accessibilityIdentifier("plan.daily")
                } header: { Text("Everyday spending per day") }
                footer: { Text("An amount you expect to spend each day, including today. Add separate known costs as planned entries so they are not counted twice.") }
            }.scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle("Plan setup").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save plan", action: save).disabled(selected.isEmpty) }
                }
        }.preferredColorScheme(.dark).tint(Theme.accent)
            .onAppear {
                guard !loaded else { return }
                loaded = true
                let available = Set(accounts.map(\.id))
                selected = plan.map { Set($0.accountIDs).intersection(available) } ?? Set(accounts.filter { $0.type == .cash || $0.type == .card }.map(\.id))
                if let plan {
                    end = max(today, min(plan.endDate, lastDay))
                    reserve = NSDecimalNumber(decimal: plan.reserve).stringValue
                    daily = NSDecimalNumber(decimal: plan.dailySpending).stringValue
                }
            }
            .alert("Cannot save plan", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
    }
    private func save() {
        do {
            let item = RunwayPlan(currencyCode: vm.state.baseCurrencyCode, accountIDs: Array(selected), endDate: end,
                                  reserve: try vm.parseBalance(from: reserve), dailySpending: try vm.parseBalance(from: daily))
            try vm.saveRunwayPlan(item)
            Haptics.success(); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct RunwayEventEditor: View {
    @EnvironmentObject private var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let plan: RunwayPlan
    let event: PlannedCashEvent?
    @State private var name: String
    @State private var kind: PlannedCashEvent.Kind
    @State private var amount: String
    @State private var date: Date
    @State private var error: String?
    init(plan: RunwayPlan, event: PlannedCashEvent? = nil) {
        self.plan = plan; self.event = event
        _name = State(initialValue: event?.name ?? "")
        _kind = State(initialValue: event?.kind ?? .expense)
        _amount = State(initialValue: event.map { NSDecimalNumber(decimal: $0.amount).stringValue } ?? "")
        _date = State(initialValue: event?.date ?? min(Date(), max(Calendar.current.startOfDay(for: Date()), plan.endDate)))
    }
    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var lowerDate: Date { min(today, event.map { Calendar.current.startOfDay(for: $0.date) } ?? today) }
    private var upperDate: Date { max(today, Calendar.current.startOfDay(for: plan.endDate)) }
    var body: some View {
        NavigationStack {
            Form {
                Section("Expected entry · \(plan.currencyCode)") {
                    Picker("Entry type", selection: $kind) {
                        Text("Expense").tag(PlannedCashEvent.Kind.expense)
                        Text("Income").tag(PlannedCashEvent.Kind.income)
                    }.pickerStyle(.segmented)
                    TextField("Entry name", text: $name)
                    TextField("Planned amount", text: $amount).keyboardType(.decimalPad)
                    DatePicker("Expected date", selection: $date, in: lowerDate...upperDate, displayedComponents: .date)
                }
                Section {
                    Text("This is a forecast entry. It will not change your balance or transaction history. When it happens, use Record actual to replace it with a real transaction.")
                        .font(.footnote).foregroundStyle(Theme.textSecondary)
                }
            }.scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle(event == nil ? "New planned entry" : "Edit planned entry").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Save entry", action: save).disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
                }
        }.preferredColorScheme(.dark).tint(Theme.accent)
            .alert("Cannot save entry", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
    }
    private func save() {
        do {
            let item = PlannedCashEvent(id: event?.id ?? UUID(), name: name, kind: kind, amount: try vm.parseAmount(from: amount), date: date)
            try vm.saveRunwayEvent(item, planID: plan.id)
            Haptics.success(); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct RunwayRecordView: View {
    @EnvironmentObject private var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let plan: RunwayPlan
    let event: PlannedCashEvent
    @State private var accountID: UUID?
    @State private var categoryID: UUID?
    @State private var amount = ""
    @State private var date = Date()
    @State private var error: String?
    @State private var loaded = false
    private var accounts: [Account] { vm.state.accounts.filter { plan.accountIDs.contains($0.id) && $0.currencyCode == plan.currencyCode } }
    private var categories: [Category] { vm.state.categories.filter { $0.isIncome == (event.kind == .income) } }
    var body: some View {
        NavigationStack {
            Form {
                Section(event.name) {
                    TextField("Actual amount", text: $amount).keyboardType(.decimalPad)
                    Picker("Account", selection: $accountID) {
                        Text("Choose account").tag(UUID?.none)
                        ForEach(accounts) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Picker("Category", selection: $categoryID) {
                        Text("Choose category").tag(UUID?.none)
                        ForEach(categories) { Text($0.name).tag(Optional($0.id)) }
                    }
                    DatePicker("Recorded date", selection: $date, in: ...Date(), displayedComponents: .date)
                }
                Section {
                    Text("Confirm only when this \(event.kind == .income ? "income has arrived" : "expense has happened"). This records a transaction, updates the selected account balance and removes the expected entry from the forecast.")
                        .font(.footnote).foregroundStyle(Theme.textSecondary)
                    if categories.isEmpty { Text("Add a matching category in Settings → Categories first.").font(.footnote).foregroundStyle(Theme.gold) }
                }
            }.scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle("Record actual").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Record", action: record).disabled(accountID == nil || categoryID == nil) }
                }
        }.preferredColorScheme(.dark).tint(Theme.accent)
            .onAppear {
                guard !loaded else { return }; loaded = true
                accountID = accounts.first?.id; categoryID = categories.first?.id
                amount = NSDecimalNumber(decimal: event.amount).stringValue
            }
            .alert("Cannot record entry", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
    }
    private func record() {
        do {
            guard let accountID, let categoryID else { return }
            try vm.recordRunwayEvent(event.id, planID: plan.id, accountID: accountID, categoryID: categoryID, amount: vm.parseAmount(from: amount), date: date)
            Haptics.success(); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

struct RunwayScenarioEditor: View {
    @EnvironmentObject private var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let plan: RunwayPlan
    let onApply: (RunwayScenario) -> Void
    @State private var purchase: String
    @State private var date: Date
    @State private var delay: Int
    @State private var excludeIncome: Bool
    @State private var error: String?
    init(plan: RunwayPlan, scenario: RunwayScenario, onApply: @escaping (RunwayScenario) -> Void) {
        self.plan = plan; self.onApply = onApply
        _purchase = State(initialValue: NSDecimalNumber(decimal: scenario.purchaseAmount).stringValue)
        let today = Calendar.current.startOfDay(for: Date())
        _date = State(initialValue: max(today, min(scenario.purchaseDate, max(today, plan.endDate))))
        _delay = State(initialValue: scenario.incomeDelayDays)
        _excludeIncome = State(initialValue: scenario.excludeExpectedIncome)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Extra purchase · \(plan.currencyCode)") {
                    TextField("Purchase amount", text: $purchase).keyboardType(.decimalPad)
                    DatePicker("Purchase date", selection: $date, in: Calendar.current.startOfDay(for: Date())...max(Calendar.current.startOfDay(for: Date()), plan.endDate), displayedComponents: .date)
                }
                Section {
                    Toggle("Exclude all expected income", isOn: $excludeIncome)
                    Stepper("Delay income by \(delay) days", value: $delay, in: 0...30).disabled(excludeIncome)
                } header: { Text("Income delay") }
                footer: { Text("Shifts every expected income by this many calendar days. Income moved beyond the horizon is excluded from this period.") }
                Section {
                    Text("Your saved plan, recorded transactions and balances stay unchanged. Clear the scenario to return to the original forecast.")
                        .font(.footnote).foregroundStyle(Theme.textSecondary)
                }
            }.scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle("What if?").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Apply scenario", action: apply) }
                }
        }.preferredColorScheme(.dark).tint(Theme.accent)
            .alert("Cannot apply scenario", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
    }
    private func apply() {
        do {
            let value = try vm.parseBalance(from: purchase)
            guard value >= 0 else { throw AppViewModel.RunwayError.invalidEvent }
            onApply(RunwayScenario(purchaseAmount: value, purchaseDate: date, incomeDelayDays: delay, excludeExpectedIncome: excludeIncome))
            Haptics.selection(); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
