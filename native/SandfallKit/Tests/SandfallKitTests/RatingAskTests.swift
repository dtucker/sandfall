import XCTest
@testable import SandfallKit

/// N16b: the review prompt waits for 8 finished pictures and asks once per app version.
final class RatingAskTests: XCTestCase {
    private func progress(done count: Int) -> GameProgress {
        var p = GameProgress([:])
        for n in 0..<count { _ = p.recordWin(n, stars: 2) }
        return p
    }

    func testWaitsForEnoughPictures() {
        XCTAssertFalse(progress(done: 0).shouldAskForRating(version: "1.0 (1)"))
        XCTAssertFalse(progress(done: GameProgress.ratingThreshold - 1).shouldAskForRating(version: "1.0 (1)"))
        XCTAssertTrue(progress(done: GameProgress.ratingThreshold).shouldAskForRating(version: "1.0 (1)"))
    }

    func testAsksOncePerVersion() {
        var p = progress(done: 12)
        p.markRatingAsked(version: "1.0 (1)")
        XCTAssertFalse(p.shouldAskForRating(version: "1.0 (1)"))
        XCTAssertTrue(p.shouldAskForRating(version: "1.1 (5)"))
    }

    func testAskSurvivesTheSaveRoundTrip() {
        var p = progress(done: 9)
        p.markRatingAsked(version: "1.0 (1)")
        XCTAssertFalse(GameProgress(p.save).shouldAskForRating(version: "1.0 (1)"))
    }
}
