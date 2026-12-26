// Which windows and MPRIS players are Spotify. No QML here, so node can test it.

// The web app's window is named after the browser and the address: chrome-, brave-, msedge-...
function isWebWindow(appId) {
  return /^[a-z-]+-open\.spotify\.com__/i.test(appId)
}

function isNativeWindow(appId) {
  return /^spotify$/i.test(appId)
}

function isNativePlayer(player) {
  return player.dbusName === "org.mpris.MediaPlayer2.spotify" || player.desktopEntry === "spotify"
}

// The native app first. A browser has one player for all its tabs, showing the latest to play, and only music sites name an album.
// shortcut: another music site in the browser passes for Spotify, match the window title if you use one.
function pick(players, webOpen) {
  const inBrowser = p => /chrom|brave|edge|vivaldi|opera|helium/i.test(p.dbusName + " " + p.desktopEntry) && p.trackAlbum
  return players.find(isNativePlayer) ?? (webOpen ? players.find(inBrowser) : null) ?? null
}

if (typeof module !== "undefined") module.exports = { isWebWindow, isNativeWindow, isNativePlayer, pick }
