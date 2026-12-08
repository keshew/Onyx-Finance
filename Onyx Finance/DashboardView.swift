import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var showAdd = false
    @State private var showAccounts = false
    private var month: DateInterval { Calendar.current.dateInterval(of: .month, for: Date())! }
    private var summary: AppViewModel.CashflowSummary { vm.cashflow(in: month) }

    var body: some View {
        ZStack {
            PremiumBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    ScreenHeading(eyebrow: "Onyx / \(Date().formatted(.dateTime.month(.wide)))", title: "Your money.")
                        .onyxEntrance()
                    balanceCard.onyxEntrance(delay: 0.05)
                    GlassCard {
                        HStack(spacing: 14) {
                            FlowMetric(title: "Income this month", value: money(summary.income), icon: "arrow.down.left", tint: Theme.mint)
                            Rectangle().fill(Theme.stroke).frame(width: 1, height: 45)
                            FlowMetric(title: "Spent this month", value: money(summary.expense), icon: "arrow.up.right", tint: Theme.gold)
                        }
                    }.onyxEntrance(delay: 0.1)
                    if vm.state.transactions.isEmpty {
                        EmptyStateCard(icon: "arrow.up.arrow.down", title: "A fresh start", message: "Your balance starts at zero. Add your first transaction or set an opening balance in Accounts.")
                            .onyxEntrance(delay: 0.15)
                    } else {
                        PremiumLineChart(title: "Spending rhythm", points: vm.dailyTrend().map { SpendPoint(day: $0.dayStart, value: NSDecimalNumber(decimal: $0.expense).doubleValue) }, accent: Theme.accent, currencyCode: vm.state.baseCurrencyCode)
                            .onyxEntrance(delay: 0.15)
                        recentTransactions.onyxEntrance(delay: 0.2)
                    }
                }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 30)
            }
        }
        .sheet(isPresented: $showAdd) { AddTransactionView().environmentObject(vm) }
        .sheet(isPresented: $showAccounts) { AccountsView().environmentObject(vm) }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack {
                Label("AVAILABLE BALANCE", systemImage: "circle.dotted")
                    .font(.system(size: 10, weight: .bold)).tracking(1.6)
                Spacer()
                Text(vm.state.baseCurrencyCode).font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 11).padding(.vertical, 7)
                    .background(Theme.bg0.opacity(0.08), in: Capsule())
            }
            VStack(alignment: .leading, spacing: 9) {
                Text(vm.totalBalanceText).font(.system(size: 43, weight: .semibold)).tracking(-1.8)
                    .monospacedDigit().minimumScaleFactor(0.45).lineLimit(1)
                Text(vm.hasOtherCurrencies ? "\(vm.state.baseCurrencyCode) accounts only · no currency conversion" : "Across \(vm.state.accounts.count) \(vm.state.accounts.count == 1 ? "account" : "accounts")")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.bg0.opacity(0.7))
            }
            HStack(spacing: 10) {
                Button { showAdd = true; Haptics.lightImpact() } label: {
                    Label("Add transaction", systemImage: "plus").font(.system(size: 14, weight: .bold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(Theme.accent).background(Theme.bg0, in: RoundedRectangle(cornerRadius: 15))
                }
                Button { showAccounts = true } label: {
                    Image(systemName: "creditcard").font(.system(size: 19)).frame(width: 50, height: 48)
                        .background(Theme.bg0.opacity(0.09), in: RoundedRectangle(cornerRadius: 15))
                }.accessibilityLabel("Manage accounts")
            }.buttonStyle(OnyxButtonStyle())
        }
        .foregroundStyle(Theme.bg0).padding(24)
        .background {
            RoundedRectangle(cornerRadius: 30).fill(LinearGradient(colors: [Color(hex: "#DAF7B1"), Theme.accent], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(alignment: .topTrailing) {
                    Circle().strokeBorder(Theme.bg0.opacity(0.04), lineWidth: 32).frame(width: 180, height: 180).offset(x: 70, y: -70).clipped()
                }.clipShape(RoundedRectangle(cornerRadius: 30))
        }
    }

    private var recentTransactions: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Latest activity").font(.system(size: 19, weight: .semibold))
                Spacer()
                Pill(text: "\(vm.state.transactions.count) total")
            }.foregroundStyle(Theme.textPrimary)
            ForEach(vm.transactionsSortedDesc().prefix(4)) { tx in TransactionRow(tx: tx) }
        }
    }
    private func money(_ value: Decimal) -> String { Fmt.money(value, code: vm.state.baseCurrencyCode) }
}
