import SwiftUI

struct PurchaseWindowView: View {
    @EnvironmentObject private var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let plan: RunwayPlan
    @State private var amount = ""
    @State private var delay = 7
    @State private var result: PurchaseWindowResult?
    @State private var error: String?
    @FocusState private var priceFocused: Bool
    var body: some View {
        NavigationStack {
            Form {
                Section("Purchase to test · \(plan.currencyCode)") {
                    TextField("Purchase price", text: $amount).keyboardType(.decimalPad).focused($priceFocused)
                    Stepper("Stress income by \(delay) days", value: $delay, in: 0...30)
                    Button("Find dates", action: calculate).foregroundStyle(Theme.accent)
                }
                if let result {
                    Section("Earliest dates within this horizon") {
                        resultRow("Income on time", date: result.onTimeDate)
                        resultRow("Income \(result.delayDays) days late", date: result.stressedDate)
                        if result.baselineAlreadyBelowReserve {
                            Text("The original plan already dips below reserve. A purchase cannot resolve that existing gap.")
                                .font(.footnote).foregroundStyle(Theme.gold)
                        }
                    }
                }
                Section {
                    Text("Each date is tested against every remaining day, your daily spending and the protected reserve. Expected income is available after that day's expenses. No date means the purchase does not fit the tested plan. Nothing is recorded or changed.")
                        .font(.footnote).foregroundStyle(Theme.textSecondary)
                }
            }.scrollDismissesKeyboard(.interactively).scrollContentBackground(.hidden).background(Theme.bg0)
                .navigationTitle("Purchase window").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.preferredColorScheme(.dark).tint(Theme.accent)
            .onChange(of: amount) { _ in result = nil }
            .onChange(of: delay) { _ in result = nil }
            .alert("Cannot test purchase", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
    }
    private func resultRow(_ title: String, date: Date?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline)
            Text(date.map { Fmt.day($0) } ?? "Does not fit within this period")
                .font(.headline).foregroundStyle(date == nil ? Theme.gold : Theme.mint)
        }.padding(.vertical, 5)
    }
    private func calculate() {
        do {
            let value = try vm.parseAmount(from: amount)
            priceFocused = false
            result = RunwayCalculator.purchaseWindow(amount: value, delayDays: delay, plan: plan, accounts: vm.state.accounts)
            Haptics.selection()
        } catch { self.error = error.localizedDescription }
    }
}
