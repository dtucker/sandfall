/// JavaScript added to the game page at start-up. The game itself needs no changes:
/// - haptics: the game already calls window.webkit.messageHandlers.haptic when it's in an app;
/// - saves: every change to a sandfall-* key is sent to the app (a moment later, batched);
/// - status bar: tells the app whether the current world's page is dark or light.
enum Bridge {
    static let script = """
    (function () {
      var post = function (name, value) { try { window.webkit.messageHandlers[name].postMessage(value); } catch (e) {} };
      var ls = window.localStorage, setItem = Storage.prototype.setItem, removeItem = Storage.prototype.removeItem;
      var timer = null;
      function flush() {
        if (timer) { clearTimeout(timer); timer = null; }
        try { setItem.call(ls, 'sandfall-savedAt', String(Date.now())); } catch (e) {}
        var save = {};
        for (var i = 0; i < ls.length; i++) { var k = ls.key(i); if (k && k.indexOf('sandfall-') === 0) save[k] = ls.getItem(k); }
        post('save', save);
      }
      var ours = function (k) { return String(k).indexOf('sandfall-') === 0 && k !== 'sandfall-savedAt'; };
      Storage.prototype.setItem = function (k, v) {
        setItem.call(this, k, v);
        if (this === ls && ours(k) && !timer) timer = setTimeout(flush, 800);
      };
      // removals (like Reset progress) are sent straight away, before the page reloads
      Storage.prototype.removeItem = function (k) {
        removeItem.call(this, k);
        if (this === ls && ours(k)) flush();
      };
      document.addEventListener('visibilitychange', function () { if (document.hidden) flush(); });

      function themeIsDark() {
        var m = document.querySelector('meta[name="theme-color"]');
        var c = (m && m.content) || getComputedStyle(document.body || document.documentElement).backgroundColor || '';
        var r, g, b, x = c.trim();
        if (x[0] === '#') {
          if (x.length === 4) x = '#' + x[1] + x[1] + x[2] + x[2] + x[3] + x[3];
          r = parseInt(x.substr(1, 2), 16); g = parseInt(x.substr(3, 2), 16); b = parseInt(x.substr(5, 2), 16);
        } else {
          var n = x.match(/[\\d.]+/g) || [255, 255, 255]; r = +n[0]; g = +n[1]; b = +n[2];
        }
        return (r * 0.3 + g * 0.59 + b * 0.11) < 128;
      }
      var lastDark = null;
      function sendTheme() { var d = themeIsDark(); if (d !== lastDark) { lastDark = d; post('theme', d); } }
      // start watching once the page exists: the world's colours change whenever its theme does
      document.addEventListener('DOMContentLoaded', function () {
        try {
          new MutationObserver(sendTheme).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme', 'style'] });
          var m = document.querySelector('meta[name="theme-color"]');
          if (m) new MutationObserver(sendTheme).observe(m, { attributes: true });
        } catch (e) {}
        sendTheme();
      });
    })();
    """
}
