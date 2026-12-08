//

import SwiftUI

struct CurrencyStepView: View {
    let currencies: [String]
    @Binding var selected: String

    private let cols = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        VStack(spacing: 12) {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Choose your base currency")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)

                    Text("This affects totals and formatting. You can change it later in Settings.")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)

                    SelectedCurrencyPill(code: selected)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Popular")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)

                    LazyVGrid(columns: cols, spacing: 10) {
                        ForEach(currencies, id: \.self) { code in
                            CurrencyChip(code: code, isSelected: code == selected) {
                                selected = code
                                Haptics.selection()
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct SelectedCurrencyPill: View {
    let code: String

    var body: some View {
        HStack {
            Text("Selected")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textTertiary)

            Spacer()

            Text(code)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(Theme.accent.opacity(0.18))
                        .overlay(Capsule().stroke(Theme.accent.opacity(0.40), lineWidth: 1))
                )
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

private struct CurrencyChip: View {
    let code: String
    let isSelected: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            Text(code)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(isSelected ? Theme.textPrimary : Theme.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isSelected ? Theme.accent.opacity(0.20) : Color.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isSelected ? Theme.accent.opacity(0.45) : Color.white.opacity(0.10), lineWidth: 1)
                        )
                )
                .shadow(color: isSelected ? Theme.accent.opacity(0.20) : .clear, radius: 14, x: 0, y: 10)
        }
        .buttonStyle(.plain)
    }
}
