import XCTest
import UIKit
@testable import Sandfall

/// The app icon is Dan's pick from Dec 1 (J4: the jar fills the icon, glare centred on the glass), the same files
/// as the wrapper app and the web version, with its dark and tinted versions (Assets.xcassets/AppIcon).
final class AppIconTests: XCTestCase {
    func testTheAppHasItsIcon() throws {
        let icons = try XCTUnwrap(Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any], "CFBundleIcons")
        let primary = try XCTUnwrap(icons["CFBundlePrimaryIcon"] as? [String: Any])
        XCTAssertEqual((primary["CFBundleIconName"] as? String) ?? "", "AppIcon")
    }
}
