import XCTest
@testable import Sandfall

/// N16: the app's icon comes from AppIcon.icon (Icon Composer). The old asset-catalog icon is gone, so if Xcode
/// didn't compile the .icon the app would have no icon at all, and this fails.
final class AppIconTests: XCTestCase {
    func testTheAppHasItsIcon() throws {
        let icons = try XCTUnwrap(Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any], "CFBundleIcons")
        let primary = try XCTUnwrap(icons["CFBundlePrimaryIcon"] as? [String: Any])
        let name = (primary["CFBundleIconName"] as? String) ?? ""
        XCTAssertEqual(name, "AppIcon")
        XCTAssertNotNil(UIImage(named: "AppIcon"), "the icon image is in the app")
    }
}
