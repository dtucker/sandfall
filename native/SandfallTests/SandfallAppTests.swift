import XCTest
@testable import Sandfall

final class SandfallAppTests: XCTestCase {
    func testHomeSubtitleUsesTheKit() {
        XCTAssertTrue(HomeView.subtitle.contains("36 worlds"))
    }
}
