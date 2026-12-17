import Foundation
import Observation
import SandfallKit

/// Where iCloud key-value storage is reached (NSUbiquitousKeyValueStore in the app, a dictionary in tests).
protocol CloudKeyValues: AnyObject {
    func dictionary(forKey key: String) -> [String: Any]?
    func set(_ value: Any?, forKey key: String)
    @discardableResult func synchronize() -> Bool
}
extension NSUbiquitousKeyValueStore: CloudKeyValues {}

/// The player's save, kept exactly as the web game and the wrapper app keep it (a `[String: String]` of
/// `sandfall-*` keys, docs/GAME.md), in two places: this device (UserDefaults, key `sandfall-save`) and iCloud
/// key-value storage (same key). The wrapper app (same bundle id) used the same two places, so updating from it
/// keeps everything: there is nothing to import, only to read.
///
/// On launch the two copies are merged (`GameProgress.merge`: the newer is the base, nothing finished is lost), and
/// whenever iCloud brings a change from another device it is merged in the same way. Every change is stamped
/// (`sandfall-savedAt`) and written to both.
///
/// Without the iCloud entitlement (Debug builds signed by a free Personal Team) the cloud store stays empty and
/// local; everything else works the same.
@MainActor @Observable
final class SaveStore {
    static let key = "sandfall-save"
    /// Keys the native app wrote loose in UserDefaults before N10 (Dan's development builds); folded in once.
    static let looseKeys = ["sandfall-level", "sandfall-seen", "sandfall-sound", "sandfall-haptics"]

    static let shared: SaveStore = {
        let fresh = ProcessInfo.processInfo.arguments.contains("-fresh")
        return fresh ? SaveStore(defaults: nil, cloud: nil) : SaveStore(defaults: .standard, cloud: NSUbiquitousKeyValueStore.default)
    }()

    private(set) var progress: GameProgress
    private let defaults: UserDefaults?
    private let cloud: CloudKeyValues?
    @ObservationIgnored private var observer: NSObjectProtocol?

    /// `defaults` nil: nothing is kept (debug `-fresh` launches and tests start from a new player).
    init(defaults: UserDefaults?, cloud: CloudKeyValues?) {
        self.defaults = defaults
        self.cloud = cloud
        cloud?.synchronize()
        var here = Self.strings(defaults?.dictionary(forKey: Self.key))
        if let d = defaults {
            for k in Self.looseKeys { if let v = d.string(forKey: k) { if here[k] == nil { here[k] = v }; d.removeObject(forKey: k) } }
        }
        let there = Self.strings(cloud?.dictionary(forKey: Self.key))
        progress = GameProgress(GameProgress.merge(GameProgress.forCurrentContent(here), GameProgress.forCurrentContent(there)))
        if progress.save != here { defaults?.set(progress.save, forKey: Self.key) }
        if progress.save != there && !progress.save.isEmpty { cloud?.set(progress.save, forKey: Self.key) }
        if let store = cloud as? NSUbiquitousKeyValueStore {
            observer = NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                                                              object: store, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.cloudChanged() }
            }
        }
    }

    /// Makes a change and keeps it (stamped, on this device and in iCloud).
    func update(_ change: (inout GameProgress) -> Void) {
        var p = progress
        change(&p)
        guard p.save != progress.save else { return }
        p.stamp()
        progress = p
        defaults?.set(p.save, forKey: Self.key)
        cloud?.set(p.save, forKey: Self.key)
        cloud?.synchronize()
    }

    /// Erase progress (Settings): settings stay; the erase reaches iCloud and wins over older copies on other devices.
    func erase() {
        let p = GameProgress(GameProgress.erased(progress.save))
        progress = p
        defaults?.set(p.save, forKey: Self.key)
        cloud?.set(p.save, forKey: Self.key)
        cloud?.synchronize()
    }

    /// iCloud brought a save from another device: merge it in, and send the merge back if it adds anything.
    func cloudChanged() {
        let there = Self.strings(cloud?.dictionary(forKey: Self.key))
        guard !there.isEmpty, there != progress.save else { return }
        let merged = GameProgress.merge(progress.save, GameProgress.forCurrentContent(there))
        if merged != progress.save {
            progress = GameProgress(merged)
            defaults?.set(merged, forKey: Self.key)
        }
        if merged != there { cloud?.set(merged, forKey: Self.key); cloud?.synchronize() }
    }

    static func strings(_ d: [String: Any]?) -> Save {
        var r: Save = [:]
        for (k, v) in d ?? [:] where k.hasPrefix("sandfall-") {
            if let s = v as? String { r[k] = s } else if let n = v as? NSNumber { r[k] = n.stringValue }
        }
        return r
    }
}

/// An in-memory stand-in for iCloud key-value storage (tests).
final class MemoryCloud: CloudKeyValues {
    var values: [String: Any] = [:]
    init(_ values: [String: Any] = [:]) { self.values = values }
    func dictionary(forKey key: String) -> [String: Any]? { values[key] as? [String: Any] }
    func set(_ value: Any?, forKey key: String) { values[key] = value }
    func synchronize() -> Bool { true }
}
