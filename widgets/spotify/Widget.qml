import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.Commons

// The Spotify web app's player, over MPRIS (the desktop's media controls). It contacts nothing itself.
// This file holds the player; each look is a file that draws it. Settings.qml picks the look.
Column {
  id: root

  readonly property bool appOpen: ToplevelManager.toplevels.values.some(window => window.appId === "chrome-open.spotify.com__-Default")
  // Chromium has one player for all its tabs, showing the latest to play. Only music sites name an album.
  // shortcut: another music site in Chromium passes for Spotify, match the window title if you use one.
  readonly property var player: appOpen ? Mpris.players.values.find(p => p.desktopEntry === "chromium" && p.trackAlbum) ?? null : null
  readonly property bool playing: player?.isPlaying ?? false
  readonly property real length: player?.length ?? last.length
  readonly property real position: Math.min(player?.position ?? 0, length)
  readonly property real progress: length > 0 ? position / length : 0
  readonly property string title: (player ? player.trackTitle : last.title) || "Spotify"
  readonly property string artist: player ? player.trackArtist : last.artist ? last.artist : appOpen ? "Nothing playing" : "Click to open"
  // The saved cover is one file, so the name it had in Chromium is added for Image to notice another cover.
  readonly property string artUrl: player ? player.trackArtUrl : last.artUrl ? Util.fileUrl(stateFolder + "/cover") + "#" + last.artUrl.split("/").pop() : ""

  // The last song, shown while nothing plays.
  readonly property string stateFolder: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/spotify"
  readonly property string song: player ? JSON.stringify([title, artist, artUrl, length]) : ""
  onSongChanged: if (song) saveTimer.restart()

  function saveSong(artUrl) {
    if (!player) return
    last.title = title
    last.artist = artist
    last.length = length
    last.artUrl = artUrl
    lastFile.writeAdapter()
  }

  readonly property var looks: ({ glass: glassLook, classic: classicLook, cover: coverLook, vinyl: vinylLook, cassette: cassetteLook })
  property string look: settings.look

  function formatTime(seconds) {
    return Math.floor(seconds / 60) + ":" + String(Math.floor(seconds % 60)).padStart(2, "0")
  }

  // The same as Super+M: Spotify lives in the music scratchpad.
  function toggleApp() {
    if (!appOpen) Quickshell.execDetached(["uwsm-app", "--", "Spotify.desktop"])
    Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.workspace.toggle_special(\"music\")"])
  }

  // The position is only worked out when asked for.
  Timer {
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: root.playing && (root.QsWindow.window?.visible ?? false)
    onTriggered: root.player.positionChanged()
  }

  FileView {
    path: decodeURIComponent(Qt.resolvedUrl("settings.json").toString().replace("file://", ""))
    watchChanges: true
    printErrors: false // absent until the first change
    onFileChanged: reload()

    JsonAdapter {
      id: settings
      property string look: "glass"
    }
  }

  FileView {
    id: lastFile
    path: root.stateFolder + "/last.json"
    atomicWrites: true
    printErrors: false // absent until the first song

    JsonAdapter {
      id: last
      property string title: ""
      property string artist: ""
      property real length: 0
      property string artUrl: "" // where Chromium had the cover, empty without one
    }
  }

  // Chromium sends a song's title, length and cover apart, so wait for all of them.
  Timer { id: saveTimer; interval: 1000; onTriggered: coverCopier.running = true }

  // Chromium deletes its own cover file. This also makes the folder.
  Process {
    id: coverCopier
    command: ["install", "-D", "-m", "600", "--", decodeURIComponent(root.artUrl.replace("file://", "")), root.stateFolder + "/cover"]
    onExited: code => root.saveSong(code === 0 ? root.artUrl : "")
  }

  Component { id: glassLook; Compact { media: root; glass: true } }
  Component { id: classicLook; Compact { media: root } }
  Component { id: coverLook; Cover { media: root } }
  Component { id: vinylLook; Vinyl { media: root } }
  Component { id: cassetteLook; Cassette { media: root } }

  Loader {
    width: parent.width
    sourceComponent: root.looks[root.look] ?? glassLook
  }
}
