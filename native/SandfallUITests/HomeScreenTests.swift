import XCTest

/// The app's name under its icon on the Home Screen ("Jar Nouveau", Dan 2026-12-05): iOS shortens long names with
/// "…", so this finds the icon on the Home Screen and saves a screenshot of it to check by eye at every size.
final class HomeScreenTests: XCTestCase {
    @MainActor
    func testNameUnderTheIcon() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-notips"]
        app.launch()
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icon = springboard.icons["Jar Nouveau"]
        XCTAssertTrue(icon.waitForExistence(timeout: 10), "the icon is named Jar Nouveau")
        // a freshly installed app lands on a later Home Screen page: swipe until it's on screen
        for _ in 0..<5 where !icon.isHittable { springboard.swipeLeft(); Thread.sleep(forTimeInterval: 0.8) }
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "home-screen", in: self)
        XCTAssertTrue(icon.isHittable, "found the icon's page")
    }
}
