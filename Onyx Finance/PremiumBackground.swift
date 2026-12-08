import SwiftUI

struct PremiumBackground: View {
    var body: some View {
        ZStack {
            Theme.bg0.ignoresSafeArea()
            RadialGradient(colors: [Theme.accent.opacity(0.075), .clear], center: .topTrailing, startRadius: 0, endRadius: 480)
                .ignoresSafeArea()
            LinearGradient(colors: [.clear, Theme.bg1.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
        .accessibilityHidden(true)
    }
}

struct GlassCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        content
            .padding(20)
            .background {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: "#1B2223"), Theme.card], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(LinearGradient(colors: [.white.opacity(0.13), .white.opacity(0.025)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .shadow(color: .black.opacity(0.14), radius: 16, y: 8)
            }
    }
}

struct Pill: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Theme.textSecondary)
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(Color.white.opacity(0.055), in: Capsule())
    }
}

struct OnyxButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    let title: String
    let icon: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                Image(systemName: icon)
            }
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(Theme.bg0)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(LinearGradient(colors: [Theme.accent, Color(hex: "#99D84D")], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 17))
        }
        .buttonStyle(OnyxButtonStyle())
    }
}

struct SubtleIcon: View {
    let symbol: String
    let hex: String
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color(hex: hex))
            .frame(width: 42, height: 42)
            .background(Color(hex: hex).opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
            .accessibilityHidden(true)
    }
}

struct ScreenHeading: View {
    let eyebrow: String
    let title: String
    var accessory: String = "circle.hexagongrid.fill"
    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 7) {
                Text(eyebrow.uppercased()).font(.system(size: 10, weight: .bold)).tracking(2.5).foregroundStyle(Theme.accent)
                Text(title).font(.system(size: 32, weight: .bold)).tracking(-1.1).foregroundStyle(Theme.textPrimary)
            }
            Spacer()
            Image(systemName: accessory).font(.system(size: 23, weight: .light))
                .foregroundStyle(Theme.accent).frame(width: 50, height: 50)
                .background(Theme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
                .accessibilityHidden(true)
        }.padding(.vertical, 10)
    }
}

struct EmptyStateCard: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        GlassCard {
            VStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 29, weight: .light))
                    .foregroundStyle(Theme.accent).frame(width: 66, height: 66)
                    .background(Theme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 23))
                Text(title).font(.system(size: 19, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                Text(message).font(.system(size: 14)).foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }.frame(maxWidth: .infinity).padding(.vertical, 18)
        }
    }
}

struct FlowMetric: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: icon).foregroundStyle(tint)
                Text(title).foregroundStyle(Theme.textSecondary)
            }.font(.system(size: 12, weight: .medium))
            Text(value).font(.system(size: 20, weight: .semibold)).monospacedDigit()
                .foregroundStyle(Theme.textPrimary).minimumScaleFactor(0.6).lineLimit(1)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct EntranceModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false
    var delay: Double
    func body(content: Content) -> some View {
        content.opacity(visible || reduceMotion ? 1 : 0)
            .offset(y: visible || reduceMotion ? 0 : 14)
            .onAppear {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.45).delay(delay)) { visible = true }
            }
    }
}

extension View {
    func onyxEntrance(delay: Double = 0) -> some View { modifier(EntranceModifier(delay: delay)) }
}
