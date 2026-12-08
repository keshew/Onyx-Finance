import SwiftUI
import Charts

struct CashRunwayView: View {
    @EnvironmentObject private var vm: AppViewModel
    @State private var configure = false
    @State private var adding = false
    @State private var editing: PlannedCashEvent?
    @State private var recording: PlannedCashEvent?
    @State private var removing: PlannedCashEvent?
    @State private var removePlan = false
    @State private var showScenario = false
    @State private var showPurchaseWindow = false
    @State private var scenario = RunwayScenario()
    private var plan: RunwayPlan? { vm.currentRunwayPlan }
    private var baseline: RunwayProjection? { plan.map { RunwayCalculator.project(plan: $0, accounts: vm.state.accounts) } }
    private var forecast: RunwayProjection? { plan.map { RunwayCalculator.project(plan: $0, accounts: vm.state.accounts, scenario: scenario) } }

    var body: some View {
        NavigationStack {
            ZStack {
                PremiumBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        ScreenHeading(eyebrow: "Dates. Bills. Breathing room.", title: "Cash runway.", accessory: "point.topleft.down.curvedto.point.bottomright.up")
                        if let plan, let forecast, let baseline {
                            planHeader(plan)
                            if forecast.missingAccountCount > 0 {
                                notice("An account in this plan was removed. Choose the accounts to include again.", icon: "creditcard.trianglebadge.exclamationmark")
                            }
                            if Calendar.current.startOfDay(for: plan.endDate) < Calendar.current.startOfDay(for: Date()) {
                                notice("This planning period has ended. Extend the horizon to continue.", icon: "calendar.badge.exclamationmark")
                            }
                            summary(forecast)
                            actions
                            if scenario.isActive { scenarioSummary(baseline: baseline, projected: forecast, plan: plan) }
                            forecastChart(forecast, baseline: baseline)
                            metrics(forecast, plan: plan)
                            stressTests(plan)
                            scheduledEntries(plan)
                            dailyBreakdown(forecast)
                            assumptions
                            Button("Delete this plan", role: .destructive) { removePlan = true }
                                .font(.system(size: 12)).padding(.top, 8)
                        } else {
                            EmptyStateCard(icon: "calendar.badge.clock", title: "See beyond your balance", message: "Choose your accounts, set a reserve, then add expected income and upcoming costs. See which days need more room.")
                            PrimaryButton(title: "Create cash plan", icon: "arrow.right") { configure = true }
                            GlassCard {
                                VStack(alignment: .leading, spacing: 18) {
                                    explanation("01", "Protect a reserve", "Keep an amount aside throughout the whole period.")
                                    explanation("02", "Follow the days", "Find a shortfall before a later income hides it.")
                                    explanation("03", "Try a what-if", "Check a purchase or delayed income before changing your plan.")
                                }
                            }
                        }
                    }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 30)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $configure) { RunwayPlanEditor(plan: plan).environmentObject(vm) }
        .sheet(isPresented: $adding) { if let plan { RunwayEventEditor(plan: plan).environmentObject(vm) } }
        .sheet(item: $editing) { event in if let plan { RunwayEventEditor(plan: plan, event: event).environmentObject(vm) } }
        .sheet(item: $recording) { event in if let plan { RunwayRecordView(plan: plan, event: event).environmentObject(vm) } }
        .sheet(isPresented: $showPurchaseWindow) {
            if let plan { PurchaseWindowView(plan: plan).environmentObject(vm) }
        }
        .sheet(isPresented: $showScenario) {
            if let plan { RunwayScenarioEditor(plan: plan, scenario: scenario) { scenario = $0 } .environmentObject(vm) }
        }
        .confirmationDialog("Delete cash plan?", isPresented: $removePlan, titleVisibility: .visible) {
            Button("Delete plan", role: .destructive) { if let plan { vm.removeRunwayPlan(plan.id) }; scenario = .init() }
        } message: { Text("This removes the plan and its expected entries. Recorded transactions and account balances stay available.") }
        .alert("Remove planned entry?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button("Cancel", role: .cancel) { removing = nil }
            Button("Remove", role: .destructive) { if let removing, let plan { vm.deleteRunwayEvent(removing.id, planID: plan.id) }; removing = nil }
        } message: { Text("Only this expected entry will be removed. No recorded transaction or balance will change.") }
        .onChange(of: vm.state.baseCurrencyCode) { _ in scenario = .init() }
        .onChange(of: vm.currentRunwayPlan?.id) { _ in scenario = .init() }
        // Changing the plan's horizon must not leave a scenario purchase outside it.
        .onChange(of: vm.currentRunwayPlan?.endDate) { end in
            if let end, scenario.purchaseDate > end { scenario.purchaseDate = end }
        }
    }

    private func planHeader(_ plan: RunwayPlan) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("Through \(plan.endDate.formatted(.dateTime.month(.abbreviated).day()))").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                Text("\(plan.currencyCode) · \(plan.accountIDs.count) selected \(plan.accountIDs.count == 1 ? "account" : "accounts")").font(.system(size: 11)).foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Button("Adjust plan") { configure = true }.font(.system(size: 12, weight: .semibold)).tint(Theme.accent)
                .frame(minHeight: 44)
        }
    }
    private func summary(_ projection: RunwayProjection) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("DAILY CAPACITY").font(.system(size: 10, weight: .bold)).tracking(1.7).foregroundStyle(Theme.textSecondary)
                Text(money(projection.dailyCapacity)).font(.system(size: 42, weight: .semibold)).tracking(-1.5).monospacedDigit()
                    .foregroundStyle(Theme.accent).minimumScaleFactor(0.5).lineLimit(1).accessibilityIdentifier("runway.dailyCapacity")
                Text("A constant daily amount that leaves your reserve intact on every day, based on the entries you listed.")
                    .font(.system(size: 12)).foregroundStyle(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                Divider().overlay(Theme.stroke)
                if let breach = projection.firstReserveBreach {
                    Label("Below reserve on \(breach.date.formatted(.dateTime.month(.abbreviated).day()))", systemImage: "exclamationmark.triangle")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.gold).accessibilityIdentifier("runway.status")
                    Text("Largest gap to reserve: \(money(projection.reserveShortfall))").font(.system(size: 12)).foregroundStyle(Theme.textSecondary)
                } else {
                    Label("Reserve holds through the period", systemImage: "checkmark.shield")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.mint).accessibilityIdentifier("runway.status")
                }
                if let day = projection.firstNegativeDay {
                    Text("Cash drops below zero on \(day.date.formatted(.dateTime.month(.abbreviated).day())).")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.gold)
                }
            }
        }
    }
    private var actions: some View {
        HStack(spacing: 12) {
            PrimaryButton(title: "Add entry", icon: "plus") { adding = true }
            Button { showScenario = true } label: {
                Label("What if?", systemImage: "slider.horizontal.3").font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.accent).frame(maxWidth: .infinity, minHeight: 52)
                    .background(Theme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 17))
            }.buttonStyle(OnyxButtonStyle())
        }
    }
    private func scenarioSummary(baseline: RunwayProjection, projected: RunwayProjection, plan: RunwayPlan) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label("What-if scenario", systemImage: "slider.horizontal.3").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.blue)
                    Spacer()
                    Button("Clear") { scenario = .init() }.font(.system(size: 12)).tint(Theme.textSecondary)
                }
                if scenario.purchaseAmount > 0 { InsightRow(title: "Extra purchase", value: money(scenario.purchaseAmount)) }
                if scenario.excludeExpectedIncome { InsightRow(title: "Expected income", value: "Excluded") }
                if scenario.incomeDelayDays > 0 { InsightRow(title: "Income delayed", value: "\(scenario.incomeDelayDays) days") }
                InsightRow(title: "Ending balance · original", value: money(baseline.endingBalance))
                InsightRow(title: "Ending balance · what-if", value: money(projected.endingBalance))
                Text("Testing a scenario does not record a transaction or change your account balances.")
                    .font(.system(size: 11)).foregroundStyle(Theme.textSecondary)
            }
        }
    }
    private func forecastChart(_ forecast: RunwayProjection, baseline: RunwayProjection) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("Projected closing balance").font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Pill(text: forecast.currencyCode)
                }
                Chart {
                    ForEach(forecast.days) { day in
                        LineMark(x: .value("Day", day.date), y: .value("Closing balance", NSDecimalNumber(decimal: day.closing).doubleValue), series: .value("Plan", "Current"))
                            .foregroundStyle(Theme.accent).lineStyle(StrokeStyle(lineWidth: 2.5))
                        PointMark(x: .value("Day", day.date), y: .value("Closing balance", NSDecimalNumber(decimal: day.closing).doubleValue))
                            .foregroundStyle(Theme.accent).symbolSize(forecast.days.count == 1 ? 24 : 0)
                    }
                    if scenario.isActive {
                        ForEach(baseline.days) { day in
                            LineMark(x: .value("Day", day.date), y: .value("Original balance", NSDecimalNumber(decimal: day.closing).doubleValue), series: .value("Plan", "Original"))
                                .foregroundStyle(Theme.blue.opacity(0.6)).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        }
                    }
                    RuleMark(y: .value("Reserve", NSDecimalNumber(decimal: forecast.reserve).doubleValue))
                        .foregroundStyle(Theme.gold).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 5]))
                }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 3)) { _ in AxisValueLabel(format: .dateTime.month(.abbreviated).day()).foregroundStyle(Theme.textTertiary) } }
                .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in AxisGridLine().foregroundStyle(Theme.stroke); AxisValueLabel().foregroundStyle(Theme.textTertiary) } }
                .chartXScale(range: .plotDimension(padding: 20)).frame(height: 180).padding(.top, 6)
                Text(scenario.isActive ? "Lime: what-if · Blue: original · Gold: reserve" : "Lime: closing balance · Gold: protected reserve")
                    .font(.system(size: 10)).foregroundStyle(Theme.textSecondary)
                Text("A day can dip below reserve before an expected income arrives, even if its closing balance is higher.")
                    .font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
            }
        }
    }
    private func metrics(_ forecast: RunwayProjection, plan: RunwayPlan) -> some View {
        GlassCard {
            VStack(spacing: 17) {
                InsightRow(title: "Starting cash", value: money(forecast.openingBalance))
                InsightRow(title: "Protected reserve", value: money(forecast.reserve))
                InsightRow(title: "Daily spending in plan", value: money(plan.dailySpending))
                InsightRow(title: "Expected income", value: money(forecast.plannedIncome))
                InsightRow(title: "Scheduled costs", value: money(forecast.plannedExpenses))
                InsightRow(title: "Projected ending balance", value: money(forecast.endingBalance))
                InsightRow(title: "Extra purchase room today", value: money(forecast.purchaseHeadroom))
            }
        }
    }
    private func stressTests(_ plan: RunwayPlan) -> some View {
        let cases = RunwayCalculator.stressCases(plan: plan, accounts: vm.state.accounts)
        return GlassCard {
            VStack(alignment: .leading, spacing: 18) {
                Text("Income stress test").font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                Text("Compare the same costs and daily spending against four income assumptions.")
                    .font(.system(size: 12)).foregroundStyle(Theme.textSecondary)
                ForEach(cases) { item in
                    Button { scenario = item.scenario; Haptics.selection() } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: item.projection.firstReserveBreach == nil ? "checkmark.shield" : "exclamationmark.triangle")
                                .foregroundStyle(item.projection.firstReserveBreach == nil ? Theme.mint : Theme.gold)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                                Text(item.projection.firstReserveBreach.map { "First reserve gap: " + Fmt.day($0.date) } ?? "Reserve holds")
                                    .font(.system(size: 11)).foregroundStyle(Theme.textSecondary)
                            }
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 6) {
                                Text(money(item.projection.dailyCapacity) + "/day").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.accent)
                                Text("Gap " + money(item.projection.reserveShortfall)).font(.system(size: 10)).foregroundStyle(Theme.textSecondary)
                            }
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }.buttonStyle(OnyxButtonStyle()).accessibilityIdentifier("runway.stress." + item.id)
                }
                Button { showPurchaseWindow = true } label: {
                    Label("Find a purchase window", systemImage: "calendar.badge.questionmark")
                        .font(.system(size: 14, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(Theme.bg0).background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                }.buttonStyle(OnyxButtonStyle())
                ShareLink(item: RunwayCalculator.report(plan: plan, accounts: vm.state.accounts)) {
                    Label("Export stress test", systemImage: "square.and.arrow.up").font(.system(size: 12, weight: .semibold))
                }.tint(Theme.accent).frame(minHeight: 44)
                Text("Tap a row to inspect that scenario. These are assumptions you can test, not probabilities or promises of future income.")
                    .font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
            }
        }
    }
    private func scheduledEntries(_ plan: RunwayPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Expected entries").font(.system(size: 19, weight: .semibold)).foregroundStyle(Theme.textPrimary)
            if plan.events.isEmpty {
                Text("Add known costs and income. Nothing is guessed from your transaction history.")
                    .font(.system(size: 13)).foregroundStyle(Theme.textSecondary)
            }
            ForEach(plan.events.sorted { $0.date == $1.date ? $0.id.uuidString < $1.id.uuidString : $0.date < $1.date }) { event in
                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Button { editing = event } label: {
                            HStack(spacing: 12) {
                                SubtleIcon(symbol: event.kind == .income ? "arrow.down.left" : "arrow.up.right", hex: event.kind == .income ? "#7CDCC8" : "#F4C887")
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(event.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                                    Text(entryDate(event, plan: plan)).font(.system(size: 11)).foregroundStyle(Theme.textSecondary)
                                }
                                Spacer(minLength: 4)
                                Text("\(event.kind == .income ? "+" : "−")\(money(event.amount))").font(.system(size: 14, weight: .semibold)).foregroundStyle(event.kind == .income ? Theme.mint : Theme.gold)
                            }.contentShape(Rectangle())
                        }.buttonStyle(OnyxButtonStyle())
                        HStack {
                            Button("Record actual") { recording = event }.font(.system(size: 12, weight: .semibold)).tint(Theme.accent)
                                .accessibilityLabel("Record \(event.name)")
                            Spacer()
                            Button("Remove", role: .destructive) { removing = event }.font(.system(size: 12))
                        }.frame(minHeight: 36)
                    }
                }
            }
        }
    }
    private func dailyBreakdown(_ forecast: RunwayProjection) -> some View {
        GlassCard {
            DisclosureGroup("Daily breakdown") {
                VStack(spacing: 16) {
                    ForEach(forecast.days) { day in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(day.date.formatted(.dateTime.month(.abbreviated).day())).font(.system(size: 12, weight: .semibold))
                                Text("In \(money(day.income)) · Out \(money(day.expenses + day.dailySpending))").font(.system(size: 10)).foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 5) {
                                Text(money(day.closing)).font(.system(size: 12, weight: .semibold))
                                if day.lowest < forecast.reserve { Text("Below reserve").font(.system(size: 10)).foregroundStyle(Theme.gold) }
                            }
                        }.foregroundStyle(Theme.textPrimary).accessibilityElement(children: .combine)
                    }
                }.padding(.top, 16)
            }.font(.system(size: 15, weight: .semibold)).tint(Theme.accent).foregroundStyle(Theme.textPrimary)
        }
    }
    private var assumptions: some View {
        Text("Only selected accounts in the plan currency are included. Expected income is counted after that day's expenses and daily spending. Overdue entries count today until recorded or removed. Entries beyond the horizon are excluded. Capacity is rounded down to the cent.")
            .font(.system(size: 11)).foregroundStyle(Theme.textTertiary).frame(maxWidth: .infinity, alignment: .leading)
    }
    private func entryDate(_ event: PlannedCashEvent, plan: RunwayPlan) -> String {
        let date = event.date.formatted(.dateTime.month(.abbreviated).day())
        if Calendar.current.startOfDay(for: event.date) < Calendar.current.startOfDay(for: Date()) { return "\(date) · overdue, counted today" }
        if Calendar.current.startOfDay(for: event.date) > Calendar.current.startOfDay(for: plan.endDate) { return "\(date) · outside horizon" }
        return "\(date) · \(event.kind.title.lowercased())"
    }
    private func notice(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon).font(.system(size: 12)).foregroundStyle(Theme.gold).frame(maxWidth: .infinity, alignment: .leading)
    }
    private func explanation(_ number: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Text(number).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                Text(text).font(.system(size: 12)).foregroundStyle(Theme.textSecondary)
            }
        }
    }
    private func money(_ amount: Decimal) -> String { Fmt.money(amount, code: plan?.currencyCode ?? vm.state.baseCurrencyCode) }
}
