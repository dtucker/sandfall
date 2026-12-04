import SwiftUI

/// N15: hardware keyboard. Menu commands with shortcuts (they show in the iPad menu bar and in the list you get by
/// holding ⌘): ⌘Z undo, ⌘P pause (and resume), ⌘R restart, ⌘↩ next level after a win, ⌘G back to the gallery.
/// They go through the app model (`AppModel.press`), which the level on screen watches; outside a level they do
/// nothing. (Focused values didn't reach the menus from inside the level's full-screen cover, and a bare Esc in a
/// menu never reached the app in simulator tests, so pause is ⌘P; Esc still closes the pause sheet, as any sheet.)
struct LevelCommands: Commands {
    let app: AppModel

    var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button("Undo Move") { app.press(.undo) }.keyboardShortcut("z")
        }
        CommandMenu("Level") {
            Button("Pause") { app.press(.pause) }.keyboardShortcut("p")
            Button("Restart Level") { app.press(.restart) }.keyboardShortcut("r")
            Button("Next Level") { app.press(.next) }.keyboardShortcut(.return, modifiers: .command)
            Divider()
            Button("Back to Gallery") { app.press(.gallery) }.keyboardShortcut("g")
        }
    }
}
