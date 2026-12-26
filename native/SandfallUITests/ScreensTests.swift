import XCTest

/// N11, N24: the screens around the levels. The title, the choice of what's next, a level (its plaque), a room's
/// wall, the Gallery of rooms, and hearting a room.
final class ScreensTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testTitleChoiceAndGallery() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "title", in: self)

        any["play"].tap()
        let card = app.pickCards.firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 15), "the choice of what's next")
        XCTAssertEqual(app.pickCards.count, 3)
        XCTAssertTrue(any["fav-note"].waitForExistence(timeout: 3), "what a favourite room does, the first few times")
        Thread.sleep(forTimeInterval: 1.4)   // dealt in
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "choose", in: self)
        let n = Int(card.identifier.dropFirst("pick-".count)) ?? -1
        card.tap()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 15), "the level opens")
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "gallery-level", in: self)   // the plaque (N20)
        // the painting and its plaque wait; a tap only sets the plaque swinging (N23)...
        any["reveal"].tap()
        Thread.sleep(forTimeInterval: 1.6)
        XCTAssertTrue(any["reveal"].exists, "a tap doesn't knock the plaque off")
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "plaque-hint", in: self)    // "Swipe the sign away"
        // ...a swipe does: it flies off, the painting crumbles, jars hop in
        app.swipePlaqueOff()
        Thread.sleep(forTimeInterval: 0.9)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "reveal-art", in: self)       // mid-way (N20d)
        Thread.sleep(forTimeInterval: 2.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "reveal-sand", in: self)
        app.buttons["Gallery"].firstMatch.tap()
        XCTAssertTrue(any["frame-\(n)"].waitForExistence(timeout: 10), "its room's wall")
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "gallery", in: self)

        app.buttons["Gallery"].firstMatch.tap()
        XCTAssertTrue(any["world-0"].waitForExistence(timeout: 10), "the Gallery of rooms")
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "worlds", in: self)
        app.terminate()
    }

    /// Hearting a room puts its next painting in the choice.
    @MainActor
    func testFavouriteRoom() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13", "-revealAuto"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["worlds"].waitForExistence(timeout: 15))
        any["worlds"].tap()
        let w = WorldSizes.sizes.count - 2   // Under the Big Top
        let heart = any["heart-\(w)"]
        for _ in 0..<12 where !heart.isHittable { app.swipeUp() }
        heart.tap()
        Thread.sleep(forTimeInterval: 0.6)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "rooms-heart", in: self)
        for _ in 0..<12 where !any["whats-next"].isHittable { app.swipeDown() }
        any["whats-next"].tap()
        XCTAssertTrue(any["pick-\(WorldSizes.start(of: w))"].waitForExistence(timeout: 15), "the favourite room's next painting is on offer")
        XCTAssertFalse(any["fav-note"].exists, "no need to explain it now")
        Thread.sleep(forTimeInterval: 1.4)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "choose-fav", in: self)
        app.terminate()
    }

    /// The hints on the choice (gentlest at the top; what a heart does) show only the first few times (N24b).
    @MainActor
    func testChoiceHintsFadeOut() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["play"].waitForExistence(timeout: 15))
        any["play"].tap()
        for k in 0..<4 {
            XCTAssertTrue(app.pickCards.firstMatch.waitForExistence(timeout: 15))
            XCTAssertEqual(any["fav-note"].exists, k < 3, "view \(k + 1)")
            any["pick-gallery"].tap()
            XCTAssertTrue(any["whats-next"].waitForExistence(timeout: 10))
            if k < 3 { any["whats-next"].tap() }
        }
        any["whats-next"].tap()
        XCTAssertTrue(app.pickCards.firstMatch.waitForExistence(timeout: 15))
        XCTAssertFalse(any["fav-note"].exists)
        Thread.sleep(forTimeInterval: 1.4)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "choose-plain", in: self)
        app.terminate()
    }

    /// A new player goes straight into the guided start.
    @MainActor
    func testGuidedStart() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-revealAuto", "-notips"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["play"].waitForExistence(timeout: 15))
        any["play"].tap()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 15), "the first painting, no choice yet")
        XCTAssertFalse(app.pickCards.firstMatch.exists)
        app.terminate()
    }
}
