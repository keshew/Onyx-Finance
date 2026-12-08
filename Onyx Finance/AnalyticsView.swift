import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var summary: AppViewModel.CashflowSummary { vm.activeCashflow }
    private var breakdown: [AppViewModel.CategoryTotal] { vm.expenseBreakdownByCategory(in: vm.activeDateInterval) }
    private var slices: [CategorySlice] {
        var result = breakdown.prefix(5).map { CategorySlice(id: $0.id, name: $0.name, value: NSDecimalNumber(decimal: $0.total).doubleValue, color: Color(hex: $0.colorHex)) }
        let remainder = breakdown.dropFirst(5).reduce(Decimal(0)) { $0 + $1.total }
        if remainder > 0 { result.append(CategorySlice(name: "Remaining categories", value: NSDecimalNumber(decimal: remainder).doubleValue, color: Theme.textTertiary)) }
        return result
    }

    var body: some View {
        ZStack {
            PremiumBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    ScreenHeading(eyebrow: "Make sense of it", title: "Money in focus.", accessory: "chart.xyaxis.line").onyxEntrance()
                    periodPicker
                    HStack {
                        Text(vm.periodCaption).font(.system(size: 12)).foregroundStyle(Theme.textSecondary)
                        Spacer()
                        Pill(text: vm.state.baseCurrencyCode)
                    }
                    if vm.activeReportingTransactions.isEmpty {
                        EmptyStateCard(icon: "chart.bar.xaxis", title: "Your story starts here", message: "Add income or expenses in \(vm.state.baseCurrencyCode). Your charts and insights will be calculated from those transactions.")
                    } else {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 18) {
                                Text("NET CASHFLOW").font(.system(size: 10, weight: .bold)).tracking(1.7).foregroundStyle(Theme.textSecondary)
                                Text(money(summary.net)).font(.system(size: 35, weight: .semibold)).tracking(-1).monospacedDigit()
                                    .foregroundStyle(summary.net >= 0 ? Theme.accent : Theme.gold).minimumScaleFactor(0.5).lineLimit(1)
                                Rectangle().fill(Theme.stroke).frame(height: 1)
                                HStack {
                                    FlowMetric(title: "Income", value: money(summary.income), icon: "arrow.down.left", tint: Theme.mint)
                                    FlowMetric(title: "Expenses", value: money(summary.expense), icon: "arrow.up.right", tint: Theme.gold)
                                }
                            }
                        }
                        if let interval = vm.activeDateInterval {
                            PremiumLineChart(title: "Cashflow over time", points: vm.trend(in: interval).map { SpendPoint(day: $0.dayStart, value: NSDecimalNumber(decimal: $0.net).doubleValue) }, accent: Theme.accent, currencyCode: vm.state.baseCurrencyCode, subtitle: vm.periodCaption)
                        }
                        if !slices.isEmpty {
                            PremiumDonutChart(title: "Where it went", slices: slices, subtitle: vm.periodCaption, currencyCode: vm.state.baseCurrencyCode)
                        }
                        insights
                        if !breakdown.isEmpty { categoryDetails }
                    }
                    Text("Based on recorded \(vm.state.baseCurrencyCode) transactions. Transfers are excluded. Other currencies are kept separate.")
                        .font(.system(size: 11)).foregroundStyle(Theme.textTertiary).frame(maxWidth: .infinity, alignment: .leading)
                }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 30)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: vm.selectedPeriod)
    }
    private var periodPicker: some View {
        HStack(spacing: 4) {
            ForEach([AppViewModel.Period.week, .month, .year, .all]) { period in
                Button { vm.selectedPeriod = period; Haptics.selection() } label: {
                    Text(period.title).font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .foregroundStyle(vm.selectedPeriod == period ? Theme.bg0 : Theme.textSecondary)
                        .background(vm.selectedPeriod == period ? Theme.accent : .clear, in: RoundedRectangle(cornerRadius: 13))
                }.buttonStyle(OnyxButtonStyle())
                    .accessibilityAddTraits(vm.selectedPeriod == period ? .isSelected : [])
            }
        }.padding(5).background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }
    private var insights: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 18) {
                Text("The details that matter").font(.system(size: 17, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                InsightRow(title: "Highest spending day", value: vm.highestSpendingDay.map { Fmt.day($0.date) } ?? "No expenses")
                InsightRow(title: "Top category", value: breakdown.first?.name ?? "No expenses")
                InsightRow(title: "Savings rate", value: summary.savingsRate.map { "\(NSDecimalNumber(decimal: $0).doubleValue.formatted(.number.precision(.fractionLength(0...1))))%" } ?? "No income yet")
                Text("Savings rate = (income − expenses) ÷ income. Opening balances are not income.")
                    .font(.system(size: 11)).foregroundStyle(Theme.textTertiary)
            }
        }
    }
    private var categoryDetails: some View {
        GlassCard {
            VStack(spacing: 18) {
                ForEach(breakdown) { item in
                    HStack(spacing: 12) {
                        SubtleIcon(symbol: item.symbol, hex: item.colorHex)
                        Text(item.name).font(.system(size: 14)).foregroundStyle(Theme.textSecondary)
                        Spacer(minLength: 4)
                        Text(money(item.total)).font(.system(size: 14, weight: .semibold)).monospacedDigit().foregroundStyle(Theme.textPrimary)
                    }.accessibilityElement(children: .combine)
                }
            }
        }
    }
    private func money(_ value: Decimal) -> String { Fmt.money(value, code: vm.state.baseCurrencyCode) }
}

struct InsightRow: View {
    let title: String
    let value: String
    var body: some View {
        HStack(alignment: .top, spacing: 18) {
            Text(title).font(.system(size: 13)).foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 0)
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.textPrimary).multilineTextAlignment(.trailing)
        }.accessibilityElement(children: .combine)
    }
}
