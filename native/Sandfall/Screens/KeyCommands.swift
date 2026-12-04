import SwiftUI

/// N15: hardware keyboard. The level on screen hands its actions to the app's menus (`focusedSceneValue`), so the
/// shortcuts show in the iPad menu bar and in the list you get by holding ⌘:
/// ⌘Z undo, ⌘R restart, Esc pause (and resume), ⌘G back to the gallery, ⌘↩ next level after a win.
@MainActor
final class LevelActions {
    let undo: (() -> Void)?
    let restart: () -> Void
    let pause: () -> Void
    let gallery: () -> Void
    /// Only once the level is finished.
    let next: (() -> Void)?
    init(undo: (() -> Void)?, restart: @escaping () -> Void, pause: @escaping () -> Void,
         gallery: @escaping () -> Void, next: (() -> Void)?) {
        self.undo = undo; self.restart = restart; self.pause = pause; self.gallery = gallery; self.next = next
    }
}

extension FocusedValues {
    @Entry var levelActions: LevelActions?
}

struct LevelCommands: Commands {
    @FocusedValue(\.levelActions) private var level

    var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button("Undo Move") { level?.undo?() }
                .keyboardShortcut("z")
                .disabled(level?.undo == nil)
        }
        CommandMenu("Level") {
            Button("Pause") { level?.pause() }
                .keyboardShortcut(.escape, modifiers: [])
                .disabled(level == nil)
            Button("Restart Level") { level?.restart() }
                .keyboardShortcut("r")
                .disabled(level == nil)
            Button("Next Level") { level?.next?() }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(level?.next == nil)
            Divider()
            Button("Back to Gallery") { level?.gallery() }
                .keyboardShortcut("g")
                .disabled(level == nil)
        }
    }
}
