import UIKit

/// QUALITY 2: pushed screens swipe back from the left edge. The worlds list, galleries and the world picker draw their
/// own headers, so they hide the navigation bar, and UIKit then turns the edge swipe off. This keeps it on whenever
/// there is a screen to go back to. (SwiftUI's NavigationStack runs on a UINavigationController underneath.)
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // not on the title (nothing to go back to), and not while a push or pop is still animating
        viewControllers.count > 1 && transitionCoordinator == nil
    }
}
