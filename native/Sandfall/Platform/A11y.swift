import Observation
import UIKit

/// The iPhone's accessibility settings the game follows, kept current (QUALITY.md section 3): Bold Text and
/// Increase Contrast change the themed type and colours; Reduce Motion and Differentiate Without Color are the
/// defaults for the game's own two switches (Settings).
@MainActor @Observable
final class A11y {
    static let shared = A11y()
    private(set) var boldText = UIAccessibility.isBoldTextEnabled
    private(set) var moreContrast = UIAccessibility.isDarkerSystemColorsEnabled
    private(set) var reduceMotion = UIAccessibility.isReduceMotionEnabled
    private(set) var withoutColor = UIAccessibility.shouldDifferentiateWithoutColor
    private(set) var voiceOver = UIAccessibility.isVoiceOverRunning

    /// Copies of Bold Text and Increase Contrast for code that isn't on the main actor (theme fonts and colours);
    /// written only by `refresh()`, on the main actor.
    nonisolated(unsafe) static var bold = false
    nonisolated(unsafe) static var contrast = false

    private init() {
        A11y.bold = boldText
        A11y.contrast = moreContrast
        let nc = NotificationCenter.default
        for name in [UIAccessibility.boldTextStatusDidChangeNotification, UIAccessibility.darkerSystemColorsStatusDidChangeNotification,
                     UIAccessibility.reduceMotionStatusDidChangeNotification, UIAccessibility.differentiateWithoutColorDidChangeNotification,
                     UIAccessibility.voiceOverStatusDidChangeNotification] {
            nc.addObserver(forName: name, object: nil, queue: .main) { _ in MainActor.assumeIsolated { A11y.shared.refresh() } }
        }
    }

    func refresh() {
        boldText = UIAccessibility.isBoldTextEnabled
        moreContrast = UIAccessibility.isDarkerSystemColorsEnabled
        reduceMotion = UIAccessibility.isReduceMotionEnabled
        withoutColor = UIAccessibility.shouldDifferentiateWithoutColor
        voiceOver = UIAccessibility.isVoiceOverRunning
        A11y.bold = boldText
        A11y.contrast = moreContrast
    }
}
