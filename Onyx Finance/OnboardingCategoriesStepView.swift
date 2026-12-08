// OnboardingCategoriesStepView.swift
import SwiftUI

struct OnboardingCategoriesStepView: View {
    @Binding var selectedPresetIndex: Int
    let presets: [StarterCategoryPreset]

    var body: some View {
        VStack(spacing: 12) {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Choose a starter set")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)

                    Text("Pick what fits you best. You can edit categories later.")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            PresetCardList(
                presets: presets.map { $0.title },
                selected: $selectedPresetIndex
            )

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Preview")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Pill(text: "\(presets[selectedPresetIndex].items.count) items")
                    }

                    CategoryPreviewPremium(items: presets[selectedPresetIndex].items)
                }
            }
        }
    }
}

private struct PresetCardList: View {
    let presets: [String]
    @Binding var selected: Int

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Array(presets.enumerated()), id: \.offset) { idx, title in
                PresetCard(
                    title: title,
                    subtitle: subtitle(for: title),
                    selected: selected == idx
                ) {
                    selected = idx
                    Haptics.selection()
                }
            }
        }
    }

    private func subtitle(for title: String) -> String {
        switch title.lowercased() {
        case "minimal": return "Clean start: just the essentials"
        case "essential": return "Best default for most users"
        case "advanced": return "More detail, more control"
        default: return "Starter set"
        }
    }
}

private struct PresetCard: View {
    let title: String
    let subtitle: String
    let selected: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            GlassCard {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(selected ? Theme.accent.opacity(0.22) : Color.white.opacity(0.06))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(selected ? Theme.accent.opacity(0.45) : Color.white.opacity(0.10), lineWidth: 1)
                            )
                        Image(systemName: icon(for: title))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(selected ? Theme.accent.opacity(0.95) : Theme.textSecondary)
                    }
                    .frame(width: 52, height: 52)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text(subtitle)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    if selected {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.mint)
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.textTertiary)
                    }
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(selected ? Theme.accent.opacity(0.30) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func icon(for t: String) -> String {
        switch t.lowercased() {
        case "minimal": return "circle.grid.3x3.fill"
        case "essential": return "sparkles"
        case "advanced": return "slider.horizontal.3"
        default: return "tag.fill"
        }
    }
}

private struct CategoryPreviewPremium: View {
    let items: [StarterCategoryItem]

    private var expenses: [StarterCategoryItem] { items.filter { !$0.isIncome } }
    private var incomes: [StarterCategoryItem] { items.filter { $0.isIncome } }

    var body: some View {
        VStack(spacing: 12) {
            if !expenses.isEmpty {
                PreviewSection(title: "Expense") {
                    ForEach(expenses) { item in
                        PreviewRow(item: item, sign: "−", signColor: Theme.textSecondary)
                    }
                }
            }

            if !incomes.isEmpty {
                PreviewSection(title: "Income") {
                    ForEach(incomes) { item in
                        PreviewRow(item: item, sign: "+", signColor: Theme.mint)
                    }
                }
            }
        }
    }
}

private struct PreviewSection<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
                Spacer()
            }

            VStack(spacing: 10) {
                content
            }
        }
    }
}

private struct PreviewRow: View {
    let item: StarterCategoryItem
    let sign: String
    let signColor: Color

    var body: some View {
        HStack(spacing: 12) {
            SubtleIcon(symbol: item.symbol, hex: item.colorHex)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text(item.isIncome ? "Income" : "Expense")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
            }

            Spacer(minLength: 0)

            Text(sign)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(signColor)
        }
        .padding(.vertical, 4)
        .overlay(Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1), alignment: .bottom)
    }
}

// OnboardingFinishStepView.swift
import SwiftUI

struct OnboardingFinishStepView: View {
    let appName: String
    let currency: String
    let categoriesCount: Int

    var body: some View {
        VStack(spacing: 12) {
            GlassCard {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Theme.mint.opacity(0.18))
                            .overlay(Circle().stroke(Theme.mint.opacity(0.30), lineWidth: 1))
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Theme.mint.opacity(0.95))
                    }
                    .frame(width: 52, height: 52)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("All set!")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Start tracking your finances right away.")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textSecondary)
                    }

                    Spacer(minLength: 0)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Summary")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)

                    SummaryRow(label: "App", value: appName)
                    SummaryRow(label: "Base currency", value: currency)
                    SummaryRow(label: "Categories", value: "\(categoriesCount)")

                    Text("You can change currency and reset data later in Settings.")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textTertiary)
                        .padding(.top, 2)
                }
            }
        }
    }
}
