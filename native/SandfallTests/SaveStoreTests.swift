import XCTest
import SandfallKit
@testable import Sandfall

/// N10: saves. A wrapper-app save on the phone and in iCloud carries over to the native app; two devices' copies
/// merge without losing anything; every change is stamped and kept in both places.
@MainActor
final class SaveStoreTests: XCTestCase {
    /// A clean UserDefaults of its own for each test.
    private lazy var defaults: UserDefaults = {
        let suite = "SaveStoreTests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: suite)!
        d.removePersistentDomain(forName: suite)
        return d
    }()

    /// What the wrapper app (v1, same bundle id) leaves behind: the web game's localStorage, mirrored by its
    /// SaveStore under `sandfall-save`, here in the 30-level-world layout an early player would still have.
    static let wrapperSave: [String: String] = [
        "sandfall-stars": "{\"L0\":3,\"L1\":2,\"L2\":1,\"L3\":3,\"L4\":2,\"L33\":1}",
        "sandfall-level": "4", "sandfall-layout": "2", "sandfall-sound": "0", "sandfall-gems": "12",
        "sandfall-seen": "{\"belt\":true}", "sandfall-savedAt": "1764000000000",
    ]

    func testAWrapperAppSaveCarriesOver() {
        defaults.set(Self.wrapperSave, forKey: SaveStore.key)
        let cloud = MemoryCloud()
        let store = SaveStore(defaults: defaults, cloud: cloud)
        let p = store.progress
        // a save from before the museum pictures starts over (content 2, Dan 2026-12-14) and keeps its settings
        XCTAssertEqual(p.stars(of: 0), 0)
        XCTAssertEqual(p.stars(of: 74), 0)
        XCTAssertEqual(p.level, 0)
        XCTAssertTrue(p.hasSeen("belt"))
        XCTAssertFalse(p.flag("sound", default: true))
        XCTAssertEqual(p.save["sandfall-gems"], "12", "legacy keys are kept")
        XCTAssertEqual(p.save["sandfall-layout"], "3")
        // the migrated save is written back to both places, in the wrapper's format
        XCTAssertEqual(defaults.dictionary(forKey: SaveStore.key) as? [String: String], p.save)
        XCTAssertEqual(cloud.dictionary(forKey: SaveStore.key) as? [String: String], p.save)
        // and reads back the same next launch
        XCTAssertEqual(SaveStore(defaults: defaults, cloud: cloud).progress.save, p.save)
    }

    func testOnlyInICloudStillCarriesOver() {
        // a new phone: nothing local, the wrapper app's iCloud copy is there
        let cloud = MemoryCloud([SaveStore.key: Self.wrapperSave])
        let store = SaveStore(defaults: defaults, cloud: cloud)
        XCTAssertEqual(store.progress.stars(of: 3), 0, "from before the museum pictures: starts over")
        XCTAssertTrue(store.progress.hasSeen("belt"))
        XCTAssertEqual(defaults.dictionary(forKey: SaveStore.key) as? [String: String], store.progress.save)
    }

    func testTwoDevicesMergeWithoutLosingAnything() {
        defaults.set(["sandfall-content": String(GameProgress.contentVersion), "sandfall-stars": "{\"L0\":1,\"L1\":1}", "sandfall-layout": "3", "sandfall-order": "[0]",
                      "sandfall-savedAt": "500"], forKey: SaveStore.key)
        let cloud = MemoryCloud([SaveStore.key: ["sandfall-content": String(GameProgress.contentVersion), "sandfall-stars": "{\"L0\":3,\"L2\":1}", "sandfall-layout": "3",
                                                 "sandfall-order": "[0,7]", "sandfall-savedAt": "900"]])
        let store = SaveStore(defaults: defaults, cloud: cloud)
        XCTAssertEqual([0, 1, 2].map(store.progress.stars(of:)), [3, 1, 1])
        XCTAssertEqual(store.progress.order, [0, 7])

        // later, another device finishes level 5 and iCloud tells us
        var other = GameProgress(cloud.dictionary(forKey: SaveStore.key) as! [String: String])
        other.recordWin(5, stars: 2)
        other.stamp()
        cloud.set(other.save, forKey: SaveStore.key)
        store.cloudChanged()
        XCTAssertEqual(store.progress.stars(of: 5), 2)
        XCTAssertEqual(store.progress.stars(of: 1), 1, "this device's own finish is still there")
        XCTAssertEqual(GameProgress(cloud.dictionary(forKey: SaveStore.key) as! [String: String]).stars(of: 1), 1,
                       "and is sent back to iCloud")
    }

    /// Settings → Erase progress: gone here and in iCloud, settings kept, and an older copy arriving from another
    /// device afterwards doesn't bring the pictures back.
    func testEraseProgressReachesICloudAndStaysErased() {
        let cloud = MemoryCloud()
        let store = SaveStore(defaults: defaults, cloud: cloud)
        store.update { p in p.setFlag("sound", false) }
        store.update { p in _ = p.recordWin(0, stars: 3) }
        let old = cloud.dictionary(forKey: SaveStore.key)!
        XCTAssertEqual(store.progress.totals.pictures, 1)
        store.erase()
        XCTAssertEqual(store.progress.totals.pictures, 0)
        XCTAssertFalse(store.progress.flag("sound", default: true), "settings stay")
        XCTAssertNil(SaveStore.strings(cloud.dictionary(forKey: SaveStore.key))["sandfall-stars"])
        cloud.values[SaveStore.key] = old   // another device still had the old copy
        store.cloudChanged()
        XCTAssertEqual(store.progress.totals.pictures, 0)
    }

    func testChangesAreStampedAndKeptInBothPlaces() {
        let cloud = MemoryCloud()
        let store = SaveStore(defaults: defaults, cloud: cloud)
        XCTAssertNil(store.progress.save["sandfall-savedAt"])
        store.update { $0.recordWin(0, stars: 3) }
        let stamp = Double(store.progress.save["sandfall-savedAt"] ?? "") ?? 0
        XCTAssertEqual(stamp, Date().timeIntervalSince1970 * 1000, accuracy: 60_000)
        XCTAssertEqual(GameProgress(defaults.dictionary(forKey: SaveStore.key) as! [String: String]).stars(of: 0), 3)
        XCTAssertEqual(GameProgress(cloud.dictionary(forKey: SaveStore.key) as! [String: String]).stars(of: 0), 3)
        let before = store.progress.save
        store.update { $0.recordWin(0, stars: 1) }
        XCTAssertEqual(store.progress.save, before, "nothing changed, nothing written")
    }

    func testLooseKeysFromDevelopmentBuildsAreFoldedIn() {
        defaults.set("12", forKey: "sandfall-level")
        defaults.set("0", forKey: "sandfall-haptics")
        defaults.set("{\"slide\":true}", forKey: "sandfall-seen")
        let store = SaveStore(defaults: defaults, cloud: nil)
        XCTAssertEqual(store.progress.level, 0, "progress from before the museum pictures starts over")
        XCTAssertFalse(store.progress.flag("haptics", default: true))
        XCTAssertTrue(store.progress.hasSeen("slide"))
        XCTAssertNil(defaults.string(forKey: "sandfall-level"))
    }

    func testFreshKeepsNothing() {
        let store = SaveStore(defaults: nil, cloud: nil)
        store.update { $0.recordWin(0, stars: 3) }
        XCTAssertEqual(store.progress.stars(of: 0), 3)
        XCTAssertNil(UserDefaults.standard.dictionary(forKey: "SaveStoreTests-never"))
    }
}
