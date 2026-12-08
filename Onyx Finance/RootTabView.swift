import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var selectedTab = 4

    var body: some View {
        TabView(selection: $selectedTab) {
            CashRunwayView().tabItem { Label("Runway", systemImage: "point.topleft.down.curvedto.point.bottomright.up") }.tag(4)
            DashboardView().tabItem { Label("Overview", systemImage: "square.grid.2x2.fill") }.tag(0)
            TransactionsView().tabItem { Label("Activity", systemImage: "arrow.up.arrow.down") }.tag(1)
            AnalyticsView().tabItem { Label("Insights", systemImage: "chart.bar.xaxis") }.tag(2)
            SettingsView().tabItem { Label("Settings", systemImage: "slider.horizontal.3") }.tag(3)
        }
        .tint(Theme.accent)
        .onChange(of: selectedTab) { _ in Haptics.selection() }
    }
}

struct RootGateView: View {
    @StateObject private var vm = AppViewModel()
    @AppStorage(OnboardingKeys.done) private var onboardingDone = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        Group {
            if onboardingDone { RootTabView() } else { OnboardingView(onboardingDone: $onboardingDone) }
        }
        .environmentObject(vm)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: onboardingDone)
        .preferredColorScheme(.dark)
    }
}
