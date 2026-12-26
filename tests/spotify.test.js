// Run: node --test tests/
const test = require("node:test"), assert = require("node:assert"), S = require("../widgets/spotify/spotify.js")

const bus = "org.mpris.MediaPlayer2."
const native = { dbusName: bus + "spotify", desktopEntry: "spotify", trackAlbum: "" }
const browser = (entry, album = "Album") => ({ dbusName: bus + "chromium.instance1", desktopEntry: entry, trackAlbum: album })

test("the web app's window in every Chromium-family browser", () => {
  for (const b of ["chrome", "brave", "msedge", "vivaldi"]) assert.ok(S.isWebWindow(b + "-open.spotify.com__-Default"))
  assert.ok(S.isWebWindow("chrome-open.spotify.com__-Profile_1"))
  for (const id of ["chromium", "chrome-youtube.com__-Default", "spotify"]) assert.ok(!S.isWebWindow(id))
  assert.ok(S.isNativeWindow("Spotify") && S.isNativeWindow("spotify") && !S.isNativeWindow("spotify-notes"))
})
test("the native player wins, with or without a window or an album", () => {
  assert.equal(S.pick([browser("chromium"), native], true), native)
  assert.equal(S.pick([native], false), native)
})
test("a browser counts only with the web app open and an album", () => {
  for (const entry of ["chromium", "google-chrome", "brave-browser", "microsoft-edge", ""]) {
    const p = browser(entry)
    assert.equal(S.pick([p], true), p)
    assert.equal(S.pick([p], false), null)
  }
  assert.equal(S.pick([browser("chromium", "")], true), null)
  assert.equal(S.pick([{ dbusName: bus + "firefox.instance_1", desktopEntry: "firefox", trackAlbum: "A" }], true), null)
  assert.equal(S.pick([], true), null)
})
