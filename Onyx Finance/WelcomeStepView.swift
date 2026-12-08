
import SwiftUI

struct WelcomeStepView: View {
    var body: some View {
        VStack(spacing: 12) {
            HeroCard()

            FeatureGrid()

            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Start with your own numbers")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)

                    BulletRow(icon: "checkmark.seal.fill", tint: Theme.mint, text: "A currency for your cash plan")
                    BulletRow(icon: "checkmark.seal.fill", tint: Theme.mint, text: "A reserve and daily cash forecast")
                    BulletRow(icon: "checkmark.seal.fill", tint: Theme.mint, text: "Zero balance. No sample transactions.")
                }
            }
        }
    }
}

private struct HeroCard: View {
    var body: some View {
        GlassCard {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Theme.accent.opacity(0.20))
                        .overlay(Circle().stroke(Theme.accent.opacity(0.35), lineWidth: 1))
                    Image(systemName: "circle.hexagongrid.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Theme.accent.opacity(0.95))
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Onyx Finance")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text("See how long your money lasts.")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
        }
    }
}

private struct FeatureGrid: View {
    private let cols = Array(repeating: GridItem(.flexible(), spacing: 10), count: 2)

    var body: some View {
        LazyVGrid(columns: cols, spacing: 10) {
            FeatureTile(icon: "bolt.fill", title: "Record", subtitle: "Income & expenses", tint: Theme.gold)
            FeatureTile(icon: "chart.line.uptrend.xyaxis", title: "Plan ahead", subtitle: "Daily cash runway", tint: Theme.mint)
            FeatureTile(icon: "sparkles", title: "Organize", subtitle: "Accounts & categories", tint: Theme.accent)
            FeatureTile(icon: "lock.shield.fill", title: "What if?", subtitle: "Purchases & delays", tint: Theme.blue)
        }
    }
}

private struct FeatureTile: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color

    var body: some View {
        GlassCard {
            HStack {
                VStack(alignment: .leading, spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(tint.opacity(0.16))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(tint.opacity(0.30), lineWidth: 1))
                        Image(systemName: icon)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(tint.opacity(0.95))
                    }
                    .frame(width: 42, height: 42)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.textPrimary)
                        Text(subtitle)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }
                }

                Spacer()
            }
        }
    }
}

private struct BulletRow: View {
    let icon: String
    let tint: Color
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(tint)
            Text(text)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 0)
        }
    }
}
