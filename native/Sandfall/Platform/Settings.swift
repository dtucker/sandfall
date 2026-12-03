import Foundation

/// The player's switches, under the web version's keys in the save ("1"/"0"), so they follow the player through
/// iCloud and carry over from the web and wrapper versions: `sandfall-sound`, `-haptics` (+ `-hapticLevel`, app only), `-cb` (colour patterns),
/// `-rmotion` (reduce motion). The last two follow the iPhone's own setting (Differentiate Without Color, Reduce
/// Motion) until the player sets them in the game.
@MainActor
enum Settings {
    static var sound: Bool {
        get { SaveStore.shared.progress.flag("sound", default: true) }
        set { SaveStore.shared.update { $0.setFlag("sound", newValue) } }
    }
    static var haptics: Bool { hapticStrength != .off }
    /// How strong the haptics are (`sandfall-hapticLevel`: 0 off, 1 gentle, 2 strong). Gentle is the default (Dan,
    /// Dec 2026: the sand rumble felt a touch aggressive). The older on/off key still turns them off.
    enum HapticStrength: Int, CaseIterable { case off = 0, gentle = 1, strong = 2
        var name: String { ["Off", "Gentle", "Strong"][rawValue] } }
    static var hapticStrength: HapticStrength {
        get {
            let p = SaveStore.shared.progress
            if let v = p.save["sandfall-hapticLevel"].flatMap(Int.init), let h = HapticStrength(rawValue: v) { return h }
            return p.flag("haptics", default: true) ? .gentle : .off
        }
        set {
            SaveStore.shared.update { p in
                p.setFlag("haptics", newValue != .off)
                p.setValue("hapticLevel", String(newValue.rawValue))
            }
        }
    }
    /// Each colour of sand carries its own texture, for telling colours apart.
    static var patterns: Bool {
        get { SaveStore.shared.progress.flag("cb", default: A11y.shared.withoutColor) }
        set { SaveStore.shared.update { $0.setFlag("cb", newValue) } }
    }
    /// No zooms, pulses or shakes. The sand still falls: that's the game.
    static var reduceMotion: Bool {
        get { SaveStore.shared.progress.flag("rmotion", default: A11y.shared.reduceMotion) }
        set { SaveStore.shared.update { $0.setFlag("rmotion", newValue) } }
    }
}
