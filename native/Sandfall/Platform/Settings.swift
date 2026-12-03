import Foundation

/// The player's switches, under the web version's keys (`sandfall-sound`, `sandfall-haptics`, "1"/"0") in the save,
/// so they follow the player through iCloud and carry over from the web and wrapper versions (N13 adds the rest).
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
}
