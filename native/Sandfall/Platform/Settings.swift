import Foundation

/// The player's switches, under the web version's keys in the save ("1"/"0"), so they follow the player through
/// iCloud and carry over from the web and wrapper versions: `sandfall-sound`, `-haptics`, `-cb` (colour patterns),
/// `-rmotion` (reduce motion). The last two follow the iPhone's own setting (Differentiate Without Color, Reduce
/// Motion) until the player sets them in the game.
@MainActor
enum Settings {
    static var sound: Bool {
        get { SaveStore.shared.progress.flag("sound", default: true) }
        set { SaveStore.shared.update { $0.setFlag("sound", newValue) } }
    }
    static var haptics: Bool {
        get { SaveStore.shared.progress.flag("haptics", default: true) }
        set { SaveStore.shared.update { $0.setFlag("haptics", newValue) } }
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
