import XCTest

/// Dan (2026-12-21): on a fresh install the first plaque took a long time to come up, and Next after the first
/// level seemed stuck for 5-10 s. This plays that path on a fresh install and prints where the main thread waited
/// (the app's debug stall watch, `-stallLog`).
final class FirstRunTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    /// Shown in the CI log (a test's print isn't): an expected, recorded issue carrying the measurement.
    func note(_ s: String) { XCTExpectFailure("timing note") { XCTFail(s) } }

    @MainActor
    func testFirstPlaqueAndFirstNext() {
        let app = XCUIApplication()
        let any = app.descendants(matching: .any)
        // a fresh install: the title, Play, level 1's plaque
        app.launchArguments = ["-fresh", "-stallLog"]
        let t0 = Date()
        app.launch()
        XCTAssertTrue(any["title"].waitForExistence(timeout: 30), "title")
        note("FIRSTRUN title after \(Date().timeIntervalSince(t0))s")
        any["play"].tap()
        XCTAssertTrue(any["frame-0"].waitForExistence(timeout: 30), "gallery")
        any["frame-0"].tap()
        let t1 = Date()
        XCTAssertTrue(any["reveal"].waitForExistence(timeout: 60), "plaque")
        note("FIRSTRUN plaque \(Date().timeIntervalSince(t1))s after Play")
        Thread.sleep(forTimeInterval: 2)
        any["reveal"].tap(); Thread.sleep(forTimeInterval: 2); any["reveal"].tap(); Thread.sleep(forTimeInterval: 3)
        note("FIRSTRUN report 1: \(any["stallReport"].label)")
        app.terminate()

        // the first real win (played by -autoplay): keepsake video, menus leave the Bauhaus look; then Next
        app.launchArguments = ["-board", "0", "-autoplay", "-revealAuto", "-stallLog"]
        app.launch()
        let next = app.buttons["Next level"]
        XCTAssertTrue(next.waitForExistence(timeout: 150), "win card")
        Thread.sleep(forTimeInterval: 1.0)
        next.tap()
        let t2 = Date()
        XCTAssertTrue(any["reveal"].waitForExistence(timeout: 60), "next plaque")
        note("FIRSTRUN next plaque \(Date().timeIntervalSince(t2))s after Next")
        Thread.sleep(forTimeInterval: 4)
        note("FIRSTRUN report 2: \(any["stallReport"].label)")
        app.terminate()
    }
}
