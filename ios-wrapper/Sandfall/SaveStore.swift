import Foundation

/// The game saves in the web view's local storage. This keeps a second copy on the phone and in
/// iCloud (key-value storage), so progress survives reinstalling the app and follows you to a new
/// phone. Whichever copy was saved most recently wins when the game starts.
final class SaveStore {
    private let key = "sandfall-save"
    private let cloud = NSUbiquitousKeyValueStore.default

    init() {
        cloud.synchronize()
    }

    private func stamp(_ save: [String: String]) -> Double {
        Double(save["sandfall-savedAt"] ?? "") ?? 0
    }

    /// The newest save we know of: on this phone or in iCloud.
    func current() -> [String: String] {
        let here = UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
        let there = cloud.dictionary(forKey: key) as? [String: String] ?? [:]
        return stamp(there) > stamp(here) ? there : here
    }

    func store(_ save: [String: String]) {
        UserDefaults.standard.set(save, forKey: key)
        cloud.set(save, forKey: key)
        cloud.synchronize()
    }

    /// Runs in the page before the game starts: if the app's copy is newer than the page's own,
    /// it replaces the page's sandfall-* keys with it.
    func restoreScript() -> String {
        let save = current()
        let data = (try? JSONSerialization.data(withJSONObject: save)) ?? Data("{}".utf8)
        let json = String(data: data, encoding: .utf8) ?? "{}"
        return """
        (function (saved) {
          try {
            var ls = window.localStorage;
            var mine = +(ls.getItem('sandfall-savedAt') || 0), theirs = +(saved['sandfall-savedAt'] || 0);
            if (theirs <= mine) return;
            var old = [];
            for (var i = 0; i < ls.length; i++) { var k = ls.key(i); if (k && k.indexOf('sandfall-') === 0) old.push(k); }
            old.forEach(function (k) { ls.removeItem(k); });
            for (var k in saved) ls.setItem(k, saved[k]);
          } catch (e) {}
        })(\(json));
        """
    }
}
