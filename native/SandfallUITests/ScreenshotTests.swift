import XCTest

/// Launches the app and saves screenshots for review. CI passes TEST_RUNNER_SCREENSHOT_DIR (xcodebuild hands it to
/// the runner as SCREENSHOT_DIR) and SCREENSHOT_DEVICE; the PNGs are written there and also kept in the xcresult.
final class ScreenshotTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testHomeScreen() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-revealAuto"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["title"].waitForExistence(timeout: 10))
        snap("home")
    }

    @MainActor
    private func snap(_ name: String) { Self.save(XCUIScreen.main.screenshot(), name: name, in: self) }

    @MainActor
    static func save(_ shot: XCUIScreenshot, name: String, in test: XCTestCase) {
        let att = XCTAttachment(screenshot: shot)
        att.name = name
        att.lifetime = .keepAlways
        test.add(att)
        let env = ProcessInfo.processInfo.environment
        guard let dir = env["SCREENSHOT_DIR"], !dir.isEmpty else { return }
        let device = env["SCREENSHOT_DEVICE"] ?? "device"
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(device)-\(name).png"))
    }
}

extension XCUIApplication {
    /// Title → the Gallery → a room's wall (N24: Play now opens the choice of what's next).
    func openRoom(_ w: Int) {
        let any = descendants(matching: .any)
        XCTAssertTrue(any["worlds"].waitForExistence(timeout: 15), "the Gallery button")
        any["worlds"].tap()
        let room = any["world-\(w)"]
        XCTAssertTrue(room.waitForExistence(timeout: 10), "the Gallery of rooms")
        for _ in 0..<12 where !room.isHittable { swipeUp() }
        room.tap()
    }
    /// The paintings on offer in the choice of what's next (N24), top (gentlest) first.
    var pickCards: XCUIElementQuery {
        descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'pick-' AND identifier != 'pick-gallery'"))
    }
    /// From the choice: plays its first (gentlest) painting; returns its level number, or -1.
    @discardableResult func pickFirst() -> Int {
        let c = pickCards.firstMatch
        guard c.waitForExistence(timeout: 15) else { XCTFail("no choice of what's next"); return -1 }
        let n = Int(c.identifier.dropFirst("pick-".count)) ?? -1
        c.tap()
        return n
    }
    /// Swipes the intro's plaque off its nail the way a player would (N23): from its middle, quickly to the right.
    func swipePlaqueOff() {
        let plaque = descendants(matching: .any)["plaque"]
        guard plaque.waitForExistence(timeout: 10) else { XCTFail("no plaque to swipe"); return }
        let from = plaque.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 280, dy: 30)), withVelocity: .fast, thenHoldForDuration: 0)
        // a slow simulator can drop the drag's middle; one more try
        if plaque.waitForExistence(timeout: 1.5), plaque.isHittable {
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 300, dy: 40)), withVelocity: .fast, thenHoldForDuration: 0)
        }
    }
}
