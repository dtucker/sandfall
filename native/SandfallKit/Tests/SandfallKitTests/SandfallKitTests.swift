import XCTest
@testable import SandfallKit

final class SandfallKitTests: XCTestCase {
    func testLevelCountMatchesTheWebVersion() {
        XCTAssertEqual(Game.levelCount, 2556)
    }

    func testPlaceSplitsWorldAndIndex() {
        XCTAssertEqual(Game.place(of: 0).world, 0)
        XCTAssertEqual(Game.place(of: 70).index, 70)
        XCTAssertEqual(Game.place(of: 71).world, 1)
        XCTAssertEqual(Game.place(of: 2555).world, 35)
        XCTAssertEqual(Game.place(of: 2555).index, 70)
    }
}
