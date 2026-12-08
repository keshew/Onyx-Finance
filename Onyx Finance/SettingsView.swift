import SwiftUI
import SafariServices
import UniformTypeIdentifiers

// Public pages supplied for this app.
enum AppLinks {
    static let privacy = URL(string: "https://www.freeprivacypolicy.com/live/88a2537f-b8e3-427a-9b8d-d8a07a8ee991")!
    static let support = URL(string: "https://docs.google.com/document/d/e/2PACX-1vTGjQa2UkdzzuUjePfjNe4hz_g3emf9eJLywacuGsv6hCjWK6nH0PUpmCoVZO61VdDMQXQm6XW6-me6/pub")!
    static let currencies = ["EUR", "USD", "GBP", "CHF", "PLN", "SEK", "NOK", "DKK", "CZK", "HUF", "RON", "TRY", "UAH", "KZT"]
}

struct SettingsView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var accounts = false
    @State private var categories = false
    @State private var activeAlert: SettingsAlert?
    @State private var page: PublicPage?
    @State private var export = false
    @State private var document = TransactionsCSV(text: "")

    var body: some View {
        ZStack {
            PremiumBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    ScreenHeading(eyebrow: "Make it yours", title: "The essentials.", accessory: "slider.horizontal.3").onyxEntrance()
                    GlassCard {
                        VStack(spacing: 20) {
                            settingsRow("Accounts", subtitle: "Balances and currencies", icon: "creditcard", tint: Theme.accent) { accounts = true }
                            Divider().overlay(Theme.stroke)
                            settingsRow("Categories", subtitle: "Organize income and spending", icon: "square.grid.2x2", tint: Theme.mint) { categories = true }
                        }
                    }.onyxEntrance(delay: 0.05)
                    GlassCard {
                        VStack(alignment: .leading, spacing: 15) {
                            Text("REPORTING CURRENCY").font(.system(size: 10, weight: .bold)).tracking(1.7).foregroundStyle(Theme.textSecondary)
                            Picker("Reporting currency", selection: Binding(get: { vm.state.baseCurrencyCode }, set: { vm.setBaseCurrency($0); Haptics.selection() })) {
                                ForEach(Array(Set(AppLinks.currencies + vm.state.accounts.map(\.currencyCode))).sorted(), id: \.self) { Text($0).tag($0) }
                            }.pickerStyle(.menu).tint(Theme.accent).frame(maxWidth: .infinity, alignment: .leading)
                            Text("Overview totals and insights include only this currency. Switching it does not convert or change your transactions.")
                                .font(.system(size: 12)).foregroundStyle(Theme.textSecondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }.onyxEntrance(delay: 0.1)
                    GlassCard {
                        VStack(spacing: 20) {
                            settingsRow("Export transactions", subtitle: "Save your full history as CSV", icon: "square.and.arrow.up", tint: Theme.blue) {
                                document = TransactionsCSV(text: FinanceExport.csv(state: vm.state))
                                export = true
                            }.disabled(vm.state.transactions.isEmpty).opacity(vm.state.transactions.isEmpty ? 0.5 : 1)
                            Divider().overlay(Theme.stroke)
                            settingsRow("Privacy policy", subtitle: "How your information is handled", icon: "hand.raised", tint: Theme.mint) { page = .privacy }
                            Divider().overlay(Theme.stroke)
                            settingsRow("Help & support", subtitle: "Questions, issues and feedback", icon: "bubble.left.and.bubble.right", tint: Theme.gold) { page = .support }
                        }
                    }.onyxEntrance(delay: 0.15)
                    GlassCard {
                        settingsRow("Reset financial data", subtitle: "Start again with a zero balance", icon: "trash", tint: Color(hex: "#F298AD")) { activeAlert = .reset }
                    }
                    Text("ONYX FINANCE")
                        .font(.system(size: 10, weight: .bold)).tracking(3)
                        .foregroundStyle(Theme.textTertiary).padding(.vertical, 12)
                }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 30)
            }
        }
        .sheet(isPresented: $accounts) { AccountsView().environmentObject(vm) }
        .sheet(isPresented: $categories) { CategoriesView().environmentObject(vm) }
        .sheet(item: $page) { SafariPage(url: $0.url, onClose: { page = nil }).ignoresSafeArea() }
        .fileExporter(isPresented: $export, document: document, contentType: .commaSeparatedText, defaultFilename: "Onyx-transactions") { result in
            if case .failure(let error) = result { activeAlert = .exportFailure(error.localizedDescription) }
        }
        .alert(item: $activeAlert) { alert in
            switch alert {
            case .reset:
                return Alert(title: Text("Reset financial data?"),
                             message: Text("All transactions, accounts, cash plans and custom categories will be deleted. A zero-balance account and starter categories will be created. Export your transactions first if you need a copy. This cannot be undone."),
                             primaryButton: .destructive(Text("Reset")) { vm.resetAllData(); Haptics.success() },
                             secondaryButton: .cancel())
            case .exportFailure(let message):
                return Alert(title: Text("Export failed"), message: Text(message), dismissButton: .default(Text("OK")))
            }
        }
    }
    private enum SettingsAlert: Identifiable {
        case reset, exportFailure(String)
        var id: String {
            switch self {
            case .reset: return "reset"
            case .exportFailure: return "export"
            }
        }
    }
    private func settingsRow(_ title: String, subtitle: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                Image(systemName: icon).font(.system(size: 19, weight: .light)).foregroundStyle(tint).frame(width: 30)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.textPrimary)
                    Text(subtitle).font(.system(size: 11)).foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.textTertiary)
            }.frame(minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(OnyxButtonStyle())
    }
}

private enum PublicPage: String, Identifiable {
    case privacy, support
    var id: String { rawValue }
    var url: URL { self == .privacy ? AppLinks.privacy : AppLinks.support }
}
private struct SafariPage: UIViewControllerRepresentable {
    let url: URL
    let onClose: () -> Void
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(Theme.accent)
        controller.delegate = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) { }
    func makeCoordinator() -> Coordinator { Coordinator(onDismiss: onClose) }
    final class Coordinator: NSObject, SFSafariViewControllerDelegate {
        let onDismiss: () -> Void
        init(onDismiss: @escaping () -> Void) { self.onDismiss = onDismiss }
        func safariViewControllerDidFinish(_ controller: SFSafariViewController) { onDismiss() }
    }
}
struct TransactionsCSV: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    var text: String
    init(text: String) { self.text = text }
    init(configuration: ReadConfiguration) throws { text = String(data: configuration.file.regularFileContents ?? Data(), encoding: .utf8) ?? "" }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: Data(text.utf8)) }
}
