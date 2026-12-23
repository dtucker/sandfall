import XCTest

/// N11: the screens around the levels. The title, a world's gallery, tapping a picture (it zooms into the level)
/// and back, the worlds list, and picking the next world at a world's end.
final class ScreensTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testTitleGalleryAndWorlds() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "title", in: self)

        any["play"].tap()
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10), "gallery")
        Thread.sleep(forTimeInterval: 1.2)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "gallery", in: self)

        any["frame-14"].tap()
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
        app.buttons["Gallery"].tap()
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10), "back in the gallery")
        Thread.sleep(forTimeInterval: 1.0)

        app.buttons["Worlds"].tap()
        XCTAssertTrue(any["world-0"].waitForExistence(timeout: 10), "worlds list")
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "worlds", in: self)
        app.terminate()
    }

    @MainActor
    func testPickTheNextWorld() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-51", "-revealAuto"]   // world 1 is 52 pictures (2026-12-19)
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["play"].waitForExistence(timeout: 15))
        any["play"].tap()
        let pick = any["pick-world"]
        // the gate is at the end of the wall; a lazy grid may not have made it yet
        XCTAssertTrue(any["frame-1"].waitForExistence(timeout: 10) || any["frame-50"].waitForExistence(timeout: 2), "gallery")
        for _ in 0..<8 where !pick.waitForExistence(timeout: 2) { app.swipeUp() }
        XCTAssertTrue(pick.waitForExistence(timeout: 10), "the gate offers the next world")
        // the gate is at the end of the wall
        for _ in 0..<6 where !pick.isHittable { app.swipeUp() }
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "gallery-end", in: self)
        pick.tap()
        let offer = any.matching(NSPredicate(format: "identifier BEGINSWITH 'offer-'"))
        XCTAssertTrue(offer.firstMatch.waitForExistence(timeout: 10), "the picker")
        XCTAssertGreaterThanOrEqual(offer.count, 2)
        Thread.sleep(forTimeInterval: 1.6)   // the postcards are dealt in (N21)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "choose", in: self)
        let id = offer.firstMatch.identifier
        let w = Int(id.dropFirst("offer-".count)) ?? -1
        offer.firstMatch.tap()
        XCTAssertTrue(any["frame-\(WorldSizes.start(of: w))"].waitForExistence(timeout: 10), "the picked world opens on its gallery")
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "new-world", in: self)
        app.terminate()
    }
}
