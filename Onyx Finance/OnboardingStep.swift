
import Foundation

enum OnboardingStep: Int, CaseIterable, Identifiable {
    case welcome, currency, categories, finish
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .welcome: return "Welcome"
        case .currency: return "Base Currency"
        case .categories: return "Categories"
        case .finish: return "Ready"
        }
    }

    var subtitle: String {
        switch self {
        case .welcome: return "A clearer view of your money"
        case .currency: return "Used for totals and formatting"
        case .categories: return "Start with a simple set"
        case .finish: return "Everything is set"
        }
    }
}


// OnboardingComponents.swift
// iOS 16 • Premium dark • No List/Section
import SwiftUI

struct OnboardingHeader: View {
    let step: OnboardingStep
    let progress: Double // 0...1

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(step.title)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text(step.subtitle)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
            }

            ProgressBar(progress: progress)
        }
    }
}

struct ProgressBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Theme.accent, Theme.mint.opacity(0.85)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geo.size.width * max(0, min(1, progress)))
                    .shadow(color: Theme.accent.opacity(0.35), radius: 12, x: 0, y: 8)
            }
        }
        .frame(height: 10)
        .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 1))
    }
}

struct OnboardingFeatureCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color

    var body: some View {
        GlassCard {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(tint.opacity(0.16))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(tint.opacity(0.30), lineWidth: 1))
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(tint.opacity(0.95))
                }
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
        }
    }
}

struct OnboardingFooterButtons: View {
    let primaryTitle: String
    let primaryIcon: String
    let primaryAction: () -> Void

    var secondaryTitle: String = "Back"
    var showSecondary: Bool = true
    let secondaryAction: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            PrimaryButton(title: primaryTitle, icon: primaryIcon, action: primaryAction)

            if showSecondary {
                Button(action: secondaryAction) {
                    Text(secondaryTitle)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white.opacity(0.05))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

import SwiftUI

// OnboardingPresets.swift
import Foundation

enum OnboardingPresets {
    static let presets: [StarterCategoryPreset] = [

        StarterCategoryPreset(
            title: "Minimal",
            items: [
                .init(name: "Needs",  symbol: "bag.fill",       colorHex: "#2ED3B7", isIncome: false),
                .init(name: "Wants",  symbol: "sparkles",       colorHex: "#FFB020", isIncome: false),
                .init(name: "Salary", symbol: "briefcase.fill", colorHex: "#8B5CF6", isIncome: true)
            ]
        ),

        StarterCategoryPreset(
            title: "Essential",
            items: [
                .init(name: "Groceries", symbol: "cart.fill",      colorHex: "#2ED3B7", isIncome: false),
                .init(name: "Dining",    symbol: "fork.knife",     colorHex: "#FFB020", isIncome: false),
                .init(name: "Transport", symbol: "car.fill",       colorHex: "#5AA7FF", isIncome: false),
                .init(name: "Bills",     symbol: "bolt.fill",      colorHex: "#7C5CFF", isIncome: false),
                .init(name: "Shopping",  symbol: "bag.fill",       colorHex: "#F472B6", isIncome: false),
                .init(name: "Salary",    symbol: "briefcase.fill", colorHex: "#8B5CF6", isIncome: true)
            ]
        ),

        StarterCategoryPreset(
            title: "Advanced",
            items: [
                .init(name: "Groceries",     symbol: "cart.fill",      colorHex: "#2ED3B7", isIncome: false),
                .init(name: "Dining",        symbol: "fork.knife",     colorHex: "#FFB020", isIncome: false),
                .init(name: "Transport",     symbol: "car.fill",       colorHex: "#5AA7FF", isIncome: false),
                .init(name: "Bills",         symbol: "bolt.fill",      colorHex: "#7C5CFF", isIncome: false),
                .init(name: "Subscriptions", symbol: "repeat",         colorHex: "#A78BFA", isIncome: false),
                .init(name: "Health",        symbol: "heart.fill",     colorHex: "#EF4444", isIncome: false),
                .init(name: "Home",          symbol: "house.fill",     colorHex: "#34D399", isIncome: false),
                .init(name: "Travel",        symbol: "airplane",       colorHex: "#60A5FA", isIncome: false),

                .init(name: "Salary",        symbol: "briefcase.fill", colorHex: "#8B5CF6", isIncome: true),
                .init(name: "Freelance",     symbol: "wand.and.stars", colorHex: "#F472B6", isIncome: true),
                .init(name: "Investments",   symbol: "chart.line.uptrend.xyaxis", colorHex: "#2DD4BF", isIncome: true)
            ]
        )
    ]
}

// OnboardingKeys.swift
import Foundation

enum OnboardingKeys {
    static let done = "premium_finance_onboarding_done_v1"
}

struct OnboardingView: View {
    @Binding var onboardingDone: Bool
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: OnboardingStep = .welcome
    @State private var selectedPresetIndex: Int = 0


    @State private var selectedCurrency: String = "EUR"
    private let presets: [StarterCategoryPreset] = OnboardingPresets.presets

    // Optional: if you want searchable currency later, we can add.
    private let currencies: [String] = [
        "EUR","USD","GBP","CHF","PLN","SEK","NOK","DKK","CZK","HUF","RON","TRY","UAH","KZT"
    ]

    var body: some View {
        ZStack {
            PremiumBackground()
            VStack(spacing: 18) {
                OnboardingHeader(step: step, progress: progress)
                    .padding(.horizontal, 20).padding(.top, 12)
                ScrollView(showsIndicators: false) {
                    Group {
                        switch step {
                        case .welcome:
                            WelcomeStepView()
                        case .currency:
                            CurrencyStepView(currencies: currencies, selected: $selectedCurrency)
                        case .categories:
                            OnboardingCategoriesStepView(selectedPresetIndex: $selectedPresetIndex, presets: presets)
                        case .finish:
                            OnboardingFinishStepView(appName: "Onyx Finance", currency: selectedCurrency, categoriesCount: presets[selectedPresetIndex].items.count)
                        }
                    }
                    .id(step)
                    .transition(.opacity)
                    .padding(.horizontal, 20).padding(.bottom, 20)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            OnboardingFooterButtons(primaryTitle: primaryTitle, primaryIcon: primaryIcon, primaryAction: next,
                                    showSecondary: step != .welcome, secondaryAction: back)
                .frame(height: 110, alignment: .top)
                .padding(.horizontal, 20).padding(.top, 12)
                .background(Theme.bg0.opacity(0.97))
                .transaction { $0.animation = nil }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: step)
        .onAppear { selectedCurrency = vm.state.baseCurrencyCode }
    }

    // MARK: - Nav
    private var progress: Double {
        Double(step.rawValue) / Double(OnboardingStep.allCases.count - 1)
    }

    private var primaryTitle: String {
        switch step {
        case .welcome: return "Continue"
        case .currency: return "Continue"
        case .categories: return "Continue"
        case .finish: return "Start"
        }
    }

    private var primaryIcon: String {
        switch step {
        case .welcome: return "arrow.right.circle.fill"
        case .currency: return "arrow.right.circle.fill"
        case .categories: return "arrow.right.circle.fill"
        case .finish: return "sparkles"
        }
    }

    private func next() {
        switch step {
        case .welcome:
            step = .currency
            Haptics.selection()

        case .currency:
            vm.configureStartingCurrency(selectedCurrency)
            step = .categories
            Haptics.selection()

        case .categories:
            step = .finish
            Haptics.selection()

        case .finish:
            vm.setStarterCategories(presets[selectedPresetIndex].items)
            onboardingDone = true
            Haptics.success()
        }
    }

    private func back() {
        guard let prev = OnboardingStep(rawValue: step.rawValue - 1) else { return }
        step = prev
        Haptics.selection()
    }
}


// MARK: - Small UI pieces

private struct CurrencyChips: View {
    let codes: [String]
    @Binding var selected: String

    var body: some View {
        FlowWrap(spacing: 10, lineSpacing: 10) {
            ForEach(codes, id: \.self) { code in
                Button {
                    selected = code
                    Haptics.selection()
                } label: {
                    Text(code)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(selected == code ? Theme.textPrimary : Theme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(selected == code ? Theme.accent.opacity(0.22) : Color.white.opacity(0.06))
                                .overlay(
                                    Capsule()
                                        .stroke(selected == code ? Theme.accent.opacity(0.45) : Color.white.opacity(0.10), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct PresetPicker: View {
    let presets: [String]
    @Binding var selectedIndex: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(Array(presets.enumerated()), id: \.offset) { idx, title in
                Button {
                    selectedIndex = idx
                    Haptics.selection()
                } label: {
                    Text(title)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(selectedIndex == idx ? Theme.textPrimary : Theme.textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selectedIndex == idx ? Color.white.opacity(0.10) : Color.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(selectedIndex == idx ? Color.white.opacity(0.18) : Color.white.opacity(0.10), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

 struct CategoryPreview: View {
    let items: [StarterCategoryItem]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(items) { item in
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

                    Text(item.isIncome ? "+" : "−")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(item.isIncome ? Theme.mint : Theme.textSecondary)
                }
                .padding(.vertical, 4)
                .overlay(
                    Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1),
                    alignment: .bottom
                )
            }
        }
    }
}

 struct SummaryRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.vertical, 6)
        .overlay(Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1), alignment: .bottom)
    }
}

/// Simple flow layout (iOS 16 compatible)
private struct FlowWrap<Content: View>: View {
    let spacing: CGFloat
    let lineSpacing: CGFloat
    let content: Content

    init(spacing: CGFloat, lineSpacing: CGFloat, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.lineSpacing = lineSpacing
        self.content = content()
    }

    var body: some View {
        GeometryReader { geo in
            self.generate(in: geo.size)
        }
        .frame(minHeight: 10)
    }

    private func generate(in size: CGSize) -> some View {
        var x: CGFloat = 0
        var y: CGFloat = 0

        return ZStack(alignment: .topLeading) {
            content
                .alignmentGuide(.leading) { d in
                    if x + d.width > size.width {
                        x = 0
                        y -= d.height + lineSpacing
                    }
                    let result = x
                    x += d.width + spacing
                    return result
                }
                .alignmentGuide(.top) { _ in
                    let result = y
                    return result
                }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
