import UIKit
import WebKit

/// Shows the game (the bundled Web/index.html) full screen, and connects it to the phone:
/// real haptics (including feeling the sand pour), the motion sensor for tilt levels, an iCloud
/// copy of the save, the share sheet for finished pictures, and a status bar that suits each world.
@MainActor
final class GameViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {
    private var webView: WKWebView!
    private let haptics = Haptics()
    private let saves = SaveStore()
    private let motion = Motion()
    private let gameCenter = GameCenter()

    /// Dark worlds get white status-bar text, light ones dark text.
    private var pageIsDark = false {
        didSet { if pageIsDark != oldValue { setNeedsStatusBarAppearanceUpdate() } }
    }
    override var preferredStatusBarStyle: UIStatusBarStyle { pageIsDark ? .lightContent : .darkContent }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    // Swipes near the bottom edge drag pots instead of leaving the app on the first try.
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .bottom }

    override func loadView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let content = config.userContentController
        // Order matters: put the saved game back before the game's own code reads it,
        // then start mirroring changes to the app.
        content.addUserScript(WKUserScript(source: saves.restoreScript(), injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.addUserScript(WKUserScript(source: Bridge.script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        for name in ["haptic", "flow", "motion", "share", "save", "theme", "progress", "gamecenter"] {
            content.add(WeakMessageHandler(self), name: name)
        }

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(named: "LaunchBG")
        webView.scrollView.backgroundColor = UIColor(named: "LaunchBG")
        webView.scrollView.contentInsetAdjustmentBehavior = .never   // the page handles the notch itself
        webView.scrollView.bounces = false
        webView.allowsLinkPreview = false
        webView.navigationDelegate = self
        #if DEBUG
        if #available(iOS 16.4, *) { webView.isInspectable = true }   // Safari > Develop can inspect it
        #endif
        self.webView = webView
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // Xcode copies the Web folder's files to the top of the app; look in a Web subfolder too, just in case.
        guard let page = Bundle.main.url(forResource: "index", withExtension: "html")
                ?? Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") else {
            assertionFailure("Web/index.html is missing from the app bundle")
            return
        }
        webView.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        gameCenter.presenter = self
        gameCenter.signIn()

        // leaving the app (a call, the home screen): stop the rumble and the motion sensor
        NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.haptics.stopFlow()
                self?.motion.stop()
            }
        }
    }

    // A puzzle needs thinking time: don't let the screen dim and lock mid-level.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        UIApplication.shared.isIdleTimerDisabled = false
    }

    // MARK: - Messages from the game

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        switch message.name {
        case "haptic":
            haptics.play(message.body as? String ?? "light")
        case "flow":
            haptics.flow((message.body as? NSNumber)?.doubleValue ?? 0)
        case "motion":
            if (message.body as? Bool) == true {
                motion.start { [weak self] degrees in
                    self?.webView.evaluateJavaScript(String(format: "window.__sfTilt && __sfTilt(%.2f)", degrees))
                }
            } else {
                motion.stop()
            }
        case "share":
            if let body = message.body as? [String: Any] { share(body) }
        case "progress":
            if let body = message.body as? [String: Any] {
                gameCenter.report(pictures: (body["pictures"] as? NSNumber)?.intValue ?? 0,
                                  worlds: (body["worlds"] as? NSNumber)?.intValue ?? 0)
            }
        case "gamecenter":
            gameCenter.showDashboard()
        case "save":
            if let save = message.body as? [String: String] { saves.store(save) }
        case "theme":
            if let dark = message.body as? Bool { pageIsDark = dark }
        default:
            break
        }
    }

    // MARK: - Sharing a finished picture

    private func share(_ body: [String: Any]) {
        guard let dataURL = body["image"] as? String,
              let comma = dataURL.firstIndex(of: ","),
              let data = Data(base64Encoded: String(dataURL[dataURL.index(after: comma)...])),
              let image = UIImage(data: data) else { return }
        var items: [Any] = [image]
        if let text = body["text"] as? String { items.append(text) }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        present(sheet, animated: true)
    }

    // MARK: - Links

    /// Anything that would leave the game (a web link) opens in Safari instead.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        if let url = navigationAction.request.url, url.scheme == "http" || url.scheme == "https" {
            await UIApplication.shared.open(url)
            return .cancel
        }
        return .allow
    }

    /// If iOS ever unloads the page in the background, bring it back.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

/// WKUserContentController keeps a strong reference to its handlers; this breaks the cycle.
final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}
