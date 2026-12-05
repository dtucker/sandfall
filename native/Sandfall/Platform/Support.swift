import MessageUI
import StoreKit
import SwiftUI
import SandfallKit

/// N16b: the support address, the App Store page, and the calm rating ask.
///
/// The two values Dan still has to give live here and nowhere else. Until they're set, Settings simply leaves out the
/// row that needs them: no "Send feedback" without an address, no "Rate Jar Nouveau" without the App Store ID (it
/// exists once the app has a record in App Store Connect). Debug launch arguments `-supportEmail a@b.c` and
/// `-appStoreID 123` fill them in for UI tests and screenshots.
@MainActor
enum Support {
    /// TODO (Dan): the support address (docs/WAITING-ON-DAN.md). Also goes in ios-wrapper/site/ for the App Store pages.
    private static let supportEmail = ""
    /// TODO (N18/N20): the app's Apple ID from App Store Connect (App Information, "Apple ID", digits only).
    private static let appStoreNumber = ""

    static var email: String? { nonEmpty(SandfallApp.arg("-supportEmail") ?? supportEmail) }
    static var appStoreID: String? { nonEmpty(SandfallApp.arg("-appStoreID") ?? appStoreNumber) }

    /// The App Store's write-a-review page for Sandfall.
    static var reviewURL: URL? {
        appStoreID.flatMap { URL(string: "https://apps.apple.com/app/id\($0)?action=write-review") }
    }

    static var subject: String { "Jar Nouveau feedback" }

    /// The details a bug report needs, filled into the email under a gap for the player's words.
    static var details: String {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        let system = UIDevice.current.systemName
        return "\n\n\n—\nJar Nouveau \(SettingsSheet.version)\n\(system) \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)\n\(deviceModel)"
    }

    /// The hardware model, such as "iPhone17,3" (the simulator reports the model it's pretending to be).
    static var deviceModel: String {
        if let sim = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return sim + " (Simulator)" }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    /// A mailto link with the subject and details, for when Mail isn't set up on the device.
    static var mailtoURL: URL? {
        guard let email else { return nil }
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = email
        c.queryItems = [URLQueryItem(name: "subject", value: subject), URLQueryItem(name: "body", value: details)]
        return c.url
    }

    // MARK: - the rating ask

    /// How many times this run has handed over to Apple's prompt. UI tests read it (`RatingAskMarker`), because
    /// XCUITest can't reliably see the prompt itself: iOS draws it in another process.
    @MainActor @Observable final class Counter { var value = 0 }
    static let askCount = Counter()
    private static var asks: Int { get { askCount.value } set { askCount.value = newValue } }

    /// On a win card: if the player has finished enough pictures and this version hasn't asked yet, waits a moment
    /// (so the card settles first) and hands over to Apple's own prompt. iOS decides whether it actually shows.
    static func askForRatingIfDue(_ request: RequestReviewAction) {
        // UI tests and screenshots start with -fresh: they only see the ask when they ask for it
        if SandfallApp.args.contains("-fresh") && !SandfallApp.args.contains("-ratingTest") { return }
        Task {
            // after the card has settled (and the win is saved, so the 8th picture counts)
            try? await Task.sleep(for: .seconds(1.6))
            let version = SettingsSheet.version
            guard SaveStore.shared.progress.shouldAskForRating(version: version) else { return }
            SaveStore.shared.update { $0.markRatingAsked(version: version) }
            asks += 1
            request()
        }
    }

    private static func nonEmpty(_ s: String) -> String? {
        let t = s.trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? nil : t
    }
}

/// Mail's own compose sheet, with the address, subject and details filled in.
struct MailComposer: UIViewControllerRepresentable {
    let to: String
    @Environment(\.dismiss) private var dismiss

    static var canSend: Bool { MFMailComposeViewController.canSendMail() }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.setToRecipients([to])
        vc.setSubject(Support.subject)
        vc.setMessageBody(Support.details, isHTML: false)
        vc.mailComposeDelegate = context.coordinator
        return vc
    }
    func updateUIViewController(_ vc: MFMailComposeViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(done: { dismiss() }) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let done: () -> Void
        init(done: @escaping () -> Void) { self.done = done }
        func mailComposeController(_ c: MFMailComposeViewController, didFinishWith r: MFMailComposeResult, error: Error?) {
            done()
        }
    }
}

/// Settings' "Feedback" section: Send feedback (Mail, else a mailto link, else copy the address) and Rate Sandfall.
/// Rows whose value isn't set yet are left out; with neither set, the section is empty and SwiftUI drops it.
struct FeedbackSection: View {
    @State private var composing = false
    @State private var copied = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        if Support.email != nil || Support.reviewURL != nil {
            Section {
                if let email = Support.email {
                    Button(copied ? "Address copied: \(email)" : "Send feedback") { send(to: email) }
                        .accessibilityIdentifier("setting-feedback")
                }
                if let url = Support.reviewURL {
                    Button("Rate Jar Nouveau") { openURL(url) }
                        .accessibilityIdentifier("setting-rate")
                }
            } header: {
                Text("Feedback")
            } footer: {
                if Support.email != nil {
                    Text("Ideas, bugs or a picture you love: the email includes the app version and your device, nothing else.")
                }
            }
            .sheet(isPresented: $composing) {
                if let email = Support.email { MailComposer(to: email).ignoresSafeArea() }
            }
        }
    }

    private func send(to email: String) {
        if MailComposer.canSend { composing = true; return }
        guard let url = Support.mailtoURL else { copy(email); return }
        openURL(url) { accepted in if !accepted { copy(email) } }
    }

    private func copy(_ email: String) {
        UIPasteboard.general.string = email
        copied = true
    }
}

/// Debug builds with `-ratingTest`: an invisible element whose identifier says how many asks this run has made.
struct RatingAskMarker: View {
    var body: some View {
        #if DEBUG
        if SandfallApp.args.contains("-ratingTest") {
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement()
                .accessibilityIdentifier("rating-asks-\(Support.askCount.value)")
                .accessibilityLabel("rating asks \(Support.askCount.value)")
        }
        #endif
    }
}
