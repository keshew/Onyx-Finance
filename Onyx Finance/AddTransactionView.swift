import SwiftUI
struct AddTransactionView: View {
    let transaction: Transaction?
    init(transaction: Transaction? = nil) { self.transaction = transaction }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    @StateObject private var toast = ToastCenter()

    @State private var type: TxType = .expense
    @State private var amountText: String = ""
    @State private var note: String = ""
    @State private var date: Date = Date()

    @State private var fromAccountId: UUID?
    @State private var toAccountId: UUID?
    @State private var categoryId: UUID?

    var body: some View {
        ZStack {
            PremiumBackground()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 14) {
                    header

                    GlassCard {
                        VStack(spacing: 12) {
                            SegmentedPills(selection: $type)
                                .onChange(of: type) { _ in
                                    Haptics.selection()
                                    normalizeForType()
                                }

                            AmountField(text: $amountText, currency: selectedCurrency)

                            if type == .transfer && vm.state.accounts.filter({ $0.currencyCode == selectedCurrency }).count < 2 {
                                Text("Add a second account in the same currency in Settings → Accounts to make a transfer.")
                                    .font(.system(size: 12)).foregroundStyle(Theme.gold)
                            }
                            accountBlock

                            if type != .transfer {
                                categoryBlock
                            }

                            dateBlock

                            PremiumTextField(title: "Note", text: $note)

                            PrimaryButton(title: primaryButtonTitle, icon: primaryButtonIcon) {
                                save()
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: type)
        .premiumToast(toast)
        .onAppear {
            bootstrapDefaults()
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(transaction == nil ? "New transaction" : "Edit transaction")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text(typeSubtitle)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.06)))
                    .overlay(Circle().stroke(Color.white.opacity(0.10), lineWidth: 1))
            }
            .buttonStyle(OnyxButtonStyle())
            .accessibilityLabel("Close transaction")
        }
    }

    private var accountBlock: some View {
        VStack(spacing: 12) {
            PremiumPicker(
                title: type == .transfer ? "From Account" : "Account",
                value: fromAccountName,
                rows: vm.state.accounts.map { ($0.id, "\($0.name) · \($0.currencyCode)") },
                selection: Binding(
                    get: { fromAccountId ?? vm.state.accounts.first?.id ?? UUID() },
                    set: { newValue in
                        fromAccountId = newValue
                        Haptics.selection()
                        if type == .transfer, toAccountId == newValue || vm.account(for: toAccountId)?.currencyCode != selectedCurrency {
                            // auto-fix if same
                            toAccountId = vm.state.accounts.first(where: { $0.id != newValue && $0.currencyCode == selectedCurrency })?.id
                        }
                    }
                )
            )

            if type == .transfer {
                PremiumPicker(
                    title: "To Account",
                    value: toAccountName,
                    rows: vm.state.accounts
                        .filter { $0.id != fromAccountId && $0.currencyCode == selectedCurrency }
                        .map { ($0.id, $0.name) },
                    selection: Binding(
                        get: { toAccountId ?? vm.state.accounts.first(where: { $0.id != fromAccountId && $0.currencyCode == selectedCurrency })?.id ?? UUID() },
                        set: { toAccountId = $0; Haptics.selection() }
                    )
                )
            }
        }
    }

    private var categoryBlock: some View {
        PremiumPicker(
            title: "Category",
            value: selectedCategoryName,
            rows: categoriesForType.map { ($0.id, $0.name) },
            selection: Binding(
                get: { categoryId ?? categoriesForType.first?.id ?? UUID() },
                set: { categoryId = $0; Haptics.selection() }
            )
        )
    }

    private var dateBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Date")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textSecondary)

            DatePicker("Transaction date", selection: $date, in: ...Date(), displayedComponents: [.date])
                .datePickerStyle(.compact)
                .labelsHidden()
                .tint(Theme.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
                )
        }
    }

    private var primaryButtonTitle: String {
        if transaction != nil { return "Save changes" }
        switch type {
        case .expense: return "Save expense"
        case .income: return "Save income"
        case .transfer: return "Save transfer"
        }
    }

    private var primaryButtonIcon: String {
        switch type {
        case .expense: return "arrow.down.circle.fill"
        case .income: return "arrow.up.circle.fill"
        case .transfer: return "arrow.left.arrow.right.circle.fill"
        }
    }

    private var typeSubtitle: String {
        switch type {
        case .expense: return "Track where money goes"
        case .income: return "Record money coming in"
        case .transfer: return "Move funds between accounts"
        }
    }

    // MARK: - Data helpers
    private var categoriesForType: [Category] {
        switch type {
        case .income:
            return vm.state.categories.filter { $0.isIncome }
        case .expense, .transfer:
            return vm.state.categories.filter { !$0.isIncome }
        }
    }

    private var selectedCurrency: String { vm.account(for: fromAccountId)?.currencyCode ?? vm.state.baseCurrencyCode }

    private var fromAccountName: String {
        vm.account(for: fromAccountId)?.name ?? "Select"
    }

    private var toAccountName: String {
        vm.account(for: toAccountId)?.name ?? "Select"
    }

    private var selectedCategoryName: String {
        vm.category(for: categoryId)?.name ?? "Select"
    }

    // MARK: - Lifecycle defaults
    private func bootstrapDefaults() {
        if let transaction {
            type = transaction.type
            amountText = NSDecimalNumber(decimal: transaction.amount).stringValue
            note = transaction.note
            date = transaction.date
            fromAccountId = transaction.accountId
            toAccountId = transaction.toAccountId
            categoryId = transaction.categoryId
            return
        }
        fromAccountId = vm.state.accounts.first?.id
        toAccountId = vm.state.accounts.dropFirst().first?.id
        categoryId = categoriesForType.first?.id
        normalizeForType()
    }

    private func normalizeForType() {
        switch type {
        case .transfer:
            categoryId = nil
            // ensure two different accounts when possible
            if fromAccountId == nil { fromAccountId = vm.state.accounts.first?.id }
            if toAccountId == nil || toAccountId == fromAccountId || vm.account(for: toAccountId)?.currencyCode != selectedCurrency {
                toAccountId = vm.state.accounts.first(where: { $0.id != fromAccountId && $0.currencyCode == selectedCurrency })?.id
            }
        case .expense, .income:
            if !categoriesForType.contains(where: { $0.id == categoryId }) { categoryId = categoriesForType.first?.id }
            // keep toAccount for later but not required
        }
    }

    // MARK: - Save
    private func save() {
        do {
            guard let from = fromAccountId else {
                toast.show(title: "Missing account", message: "Please select an account.", icon: "creditcard.fill")
                Haptics.error()
                return
            }

            let amount = try vm.parseAmount(from: amountText)

            let updated = Transaction(
                id: transaction?.id ?? UUID(), type: type, amount: amount,
                currencyCode: selectedCurrency, date: date, note: note,
                accountId: from, categoryId: type == .transfer ? nil : categoryId,
                toAccountId: type == .transfer ? toAccountId : nil
            )
            if transaction != nil {
                try vm.updateTransaction(updated)
            } else {
                try vm.addTransaction(type: type, amount: amount, date: date, note: note,
                                      accountId: from, categoryId: categoryId,
                                      toAccountId: toAccountId, currencyCode: selectedCurrency)
            }

            Haptics.success()
            dismiss()

        } catch {
            toast.show(title: "Cannot save", message: error.localizedDescription, icon: "xmark.octagon.fill")
            Haptics.error()
        }
    }
}

import Foundation

extension AppViewModel {
    func addExpense(amount: Decimal, date: Date, note: String, accountId: UUID, categoryId: UUID) throws {
        try addTransaction(type: .expense, amount: amount, date: date, note: note, accountId: accountId, categoryId: categoryId, toAccountId: nil)
    }

    func addIncome(amount: Decimal, date: Date, note: String, accountId: UUID, categoryId: UUID) throws {
        try addTransaction(type: .income, amount: amount, date: date, note: note, accountId: accountId, categoryId: categoryId, toAccountId: nil)
    }

    func addTransfer(amount: Decimal, date: Date, note: String, fromAccountId: UUID, toAccountId: UUID) throws {
        try addTransaction(type: .transfer, amount: amount, date: date, note: note, accountId: fromAccountId, categoryId: nil, toAccountId: toAccountId)
    }
}


struct SegmentedPills: View {
    @Binding var selection: TxType

    var body: some View {
        HStack(spacing: 10) {
            ForEach(TxType.allCases) { t in
                Button {
                    selection = t
                } label: {
                    Text(title(for: t))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(selection == t ? Theme.bg0 : Theme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 14)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(selection == t ? Theme.accent : Color.white.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(selection == t ? Color.white.opacity(0.16) : Color.white.opacity(0.10), lineWidth: 1)
                        )
                }
                .buttonStyle(OnyxButtonStyle())
                .accessibilityAddTraits(selection == t ? .isSelected : [])
            }
        }
    }

    private func title(for t: TxType) -> String {
        switch t {
        case .expense: return "Expense"
        case .income: return "Income"
        case .transfer: return "Transfer"
        }
    }
}

struct AmountField: View {
    @Binding var text: String
    let currency: String

    var body: some View {
        HStack(spacing: 10) {
            Text(currency)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textTertiary)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.white.opacity(0.06)))
                .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 1))

            TextField("Amount", text: $text)
                .keyboardType(.decimalPad)
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
        )
    }
}

struct PremiumTextField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textSecondary)

            TextField("Optional", text: $text)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
                )
        }
    }
}

struct PremiumPicker: View {
    let title: String
    let value: String
    let rows: [(UUID, String)]
    @Binding var selection: UUID

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textSecondary)

            Menu {
                ForEach(rows, id: \.0) { id, name in
                    Button(name) { selection = id }
                }
            } label: {
                HStack {
                    Text(value)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.textTertiary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.05))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
        }
    }
}
