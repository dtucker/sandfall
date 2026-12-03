import Foundation

/// The player's switches, under the web version's keys so a save carries over (N10 moves saves to iCloud; N13
/// adds the settings screen).
enum Settings {
    static var sound: Bool {
        get { UserDefaults.standard.string(forKey: "sandfall-sound") != "0" }
        set { UserDefaults.standard.set(newValue ? "1" : "0", forKey: "sandfall-sound") }
    }
    static var haptics: Bool {
        get { UserDefaults.standard.string(forKey: "sandfall-haptics") != "0" }
        set { UserDefaults.standard.set(newValue ? "1" : "0", forKey: "sandfall-haptics") }
    }
}
