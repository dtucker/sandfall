import Foundation

/// N16b: when to hand the player Apple's own review prompt. Decided by Dan (2026-12-03): no "Enjoying Sandfall?"
/// question first; only on a win card, never mid-level; only once a few pictures are finished; at most once per app
/// version. iOS itself then decides whether to show it (at most 3 times a year). The version asked in is kept under
/// `sandfall-ratingAsked`, so it follows the save through iCloud and isn't asked again on the player's other devices.
extension GameProgress {
    /// Pictures finished before the first ask.
    public static let ratingThreshold = 8

    /// True when a win card in this app version may call the review prompt.
    public func shouldAskForRating(version: String) -> Bool {
        totals.pictures >= Self.ratingThreshold && save["sandfall-ratingAsked"] != version
    }

    /// Remembers that this version has asked (call it as the prompt is requested, whether or not iOS shows it).
    public mutating func markRatingAsked(version: String) { setValue("ratingAsked", version) }
}
