import SwiftUI

@main
struct PremiumFinanceApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            RootContentView()
        }
    }
}
