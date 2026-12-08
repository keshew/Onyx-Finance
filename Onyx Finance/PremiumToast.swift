
import SwiftUI

struct PremiumToast: View {
    let title: String
    let message: String
    var icon: String = "exclamationmark.triangle.fill"

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.gold.opacity(0.95))
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text(message)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.black.opacity(0.55))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
                .shadow(color: .black.opacity(0.45), radius: 18, x: 0, y: 10)
        )
        .padding(.horizontal, 16)
    }
}

@MainActor
final class ToastCenter: ObservableObject {
    @Published var isVisible: Bool = false
    @Published var title: String = ""
    @Published var message: String = ""
    @Published var icon: String = "exclamationmark.triangle.fill"

    private var task: Task<Void, Never>?

    func show(title: String, message: String, icon: String = "exclamationmark.triangle.fill", duration: UInt64 = 2_000_000_000) {
        self.title = title
        self.message = message
        self.icon = icon

        task?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.92)) {
            isVisible = true
        }

        task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: duration)
            guard !Task.isCancelled, let self else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.92)) {
                self.isVisible = false
            }
        }
    }
}

struct ToastHostModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var toast: ToastCenter

    func body(content: Content) -> some View {
        ZStack {
            content

            VStack {
                if toast.isVisible {
                    PremiumToast(title: toast.title, message: toast.message, icon: toast.icon)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .padding(.top, 10)
                }
                Spacer()
            }
            .allowsHitTesting(false)
        }
    }
}

extension View {
    func premiumToast(_ toast: ToastCenter) -> some View {
        modifier(ToastHostModifier(toast: toast))
    }
}

import UIKit

enum Haptics {
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
    static func lightImpact() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
