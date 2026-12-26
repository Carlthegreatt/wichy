import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.Commons
import "spotify.js" as Spotify

// Spotify's player (the native app or the web app), over MPRIS, the desktop's media controls.
// The only thing it fetches is the native app's cover, from the HTTPS address the app gives.
// This file holds the player; each look is a file that draws it. Settings.qml picks the look.
Column {
  id: root

  readonly property var windowIds: ToplevelManager.toplevels.values.map(window => window.appId)
  readonly property var player: Spotify.pick(Mpris.players.values, windowIds.some(Spotify.isWebWindow))
  // The native app keeps its player when its window is closed to the tray.
  readonly property bool appOpen: windowIds.some(id => Spotify.isNativeWindow(id) || Spotify.isWebWindow(id)) || (player !== null && Spotify.isNativePlayer(player))
  // The native app has a player before it has a song.
  readonly property var track: player?.trackTitle ? player : null
  readonly property bool playing: player?.isPlaying ?? false
  // 0 is unknown, as for a live stream: Chromium then gives an endless one.
  readonly property real length: !track ? last.length : track.lengthSupported && track.length < 1e7 ? track.length : 0
  readonly property string lengthText: track && !length ? "--:--" : formatTime(length)
  readonly property real position: !track ? 0 : length > 0 ? Math.min(track.position, length) : track.position
  readonly property real progress: length > 0 ? position / length : 0
  readonly property string title: (track ? track.trackTitle : last.title) || "Spotify"
  readonly property string artist: track ? track.trackArtist : last.artist ? last.artist : appOpen ? "Nothing playing" : "Click to open"

  // The last song, shown while nothing plays.
  readonly property string stateFolder: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/wichy/spotify"
  // The saved cover is one file, so the name it had is added for Image to notice another cover.
  readonly property string savedArtUrl: last.artUrl ? Util.fileUrl(stateFolder + "/cover") + "#" + last.artUrl.split("/").pop() : ""
  readonly property string trackArtUrl: track?.trackArtUrl ?? ""
  // A browser's cover is a file. One on the network is shown once it has been downloaded.
  readonly property string artUrl: !track ? savedArtUrl : trackArtUrl.startsWith("file://") ? trackArtUrl : trackArtUrl && trackArtUrl === last.artUrl ? savedArtUrl : ""
  readonly property string song: track ? JSON.stringify([title, artist, trackArtUrl, length]) : ""
  onSongChanged: if (song) saveTimer.restart()

  function saveSong(artUrl) {
    if (!track) return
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

  // Shows or hides the scratchpad Spotify is in, else focuses its window, else opens it.
  function toggleApp() {
    const windows = Hyprland.toplevels.values
    const window = windows.find(w => Spotify.isNativeWindow(w.wayland?.appId ?? "")) ?? windows.find(w => Spotify.isWebWindow(w.wayland?.appId ?? ""))
    if (!window) {
      // omarchy-launch-spotify prefers the native app. Without it, a web app launcher of the user's own keeps its flags.
      Quickshell.execDetached(["bash", "-c", '[[ ! -x /usr/bin/spotify && -f ${XDG_DATA_HOME:-~/.local/share}/applications/Spotify.desktop ]] && exec uwsm-app -- Spotify.desktop; exec omarchy-launch-spotify'])
      return
    }
    const space = window.workspace?.name ?? ""
    Quickshell.execDetached(["hyprctl", "dispatch", space.startsWith("special:")
      ? "hl.dsp.workspace.toggle_special(" + JSON.stringify(space.slice(8)) + ")"
      : "hl.dsp.focus({ window = \"address:0x" + window.address + "\" })"])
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
    path: Quickshell.env("WICHY_STORE") + "/spotify/settings.json"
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
      property string artUrl: "" // where the player had the cover, empty without one
    }
  }

  // Chromium sends a song's title, length and cover apart, so wait for all of them.
  Timer { id: saveTimer; interval: 1000; onTriggered: coverCopier.start() }

  // Keeps a copy of the cover, as Chromium deletes its own. A download is HTTPS only, limited in time and size.
  Process {
    id: coverCopier

    property string from

    function start() {
      if (running) return // onExited comes back for the newer song
      from = root.trackArtUrl
      const remote = from.startsWith("https://")
      if (remote && from === last.artUrl) return root.saveSong(from)
      if (!remote && !from.startsWith("file://")) return root.saveSong("")
      command = ["bash", "-c", 'mkdir -p -- "$1" && t=$(mktemp "$1/cover.XXXXXX") || exit 1; '
        + 'if [[ $2 == /* ]]; then cp -- "$2" "$t"; else curl -sfg --proto =https --max-time 10 --max-filesize 5000000 -o "$t" -- "$2"; fi '
        + '&& mv -f -- "$t" "$1/cover" || { rm -f -- "$t"; exit 1; }',
        "cover", root.stateFolder, remote ? from : decodeURIComponent(from.replace("file://", ""))]
      running = true
    }

    onExited: code => from === root.trackArtUrl ? root.saveSong(code === 0 ? from : "") : saveTimer.restart()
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
