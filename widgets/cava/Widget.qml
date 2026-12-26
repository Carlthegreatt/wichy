import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// cava, which must be installed. It prints one line of bar heights per frame (see cava.conf); this draws them.
Item {
  id: root

  readonly property int barCount: 24 // `bars` in cava.conf
  // Narrower gaps when a large text size would leave no room for the bars.
  readonly property int gap: Math.min(Style.space(3), Math.floor(width / (2 * barCount)))
  readonly property int barWidth: Math.max(1, Math.floor((width - (barCount - 1) * gap) / barCount))
  readonly property var colorNames: ["red", "yellow", "green", "cyan", "blue", "magenta"]
  property var levels: [] // 0-100, bass first

  property real fixedHeight: 0 // set by the host once the user picks a height
  implicitHeight: fixedHeight || Style.space(176)

  // Hidden on this workspace: pause cava with the terminal's Ctrl-S, and go on with Ctrl-Q. Quitting it would make it
  // learn the volume again each time, with the bars jumping.
  readonly property bool shown: QsWindow.window?.visible ?? false // no window while hidden
  onShownChanged: cava.write(shown ? "\x11" : "\x13")

  // Older themes name their colors color1 to color6 instead.
  readonly property var legacyNames: ({ red: "color1", green: "color2", yellow: "color3", blue: "color4", magenta: "color5", cyan: "color6" })

  function ansiColor(name) {
    var find = key => new RegExp("^\\s*" + key + "\\s*=\\s*[\"']?(#[0-9a-fA-F]{6})", "m").exec(themeColors.text)
    var match = find(name) || find(legacyNames[name])
    return match ? match[1] : String(Commons.Color.foreground)
  }

  WatchedFile {
    id: themeColors
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/colors.toml"
  }

  // A theme switch replaces the watched folder, so read again when the shell's own colors change.
  Connections {
    target: Commons.Color
    function onShellValuesChanged() { themeColors.reread() }
  }

  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    height: parent.height
    spacing: root.gap

    Repeater {
      model: root.barCount

      Rectangle {
        required property int index

        anchors.bottom: parent.bottom
        width: root.barWidth
        height: Math.max(2, Math.round((root.levels[index] || 0) / 100 * root.height))
        color: root.ansiColor(root.colorNames[Math.floor(index * root.colorNames.length / root.barCount)])
      }
    }
  }

  Timer {
    interval: 1000
    running: root.shown && !cava.running
    onTriggered: cava.running = true
  }

  Process {
    id: cava
    // `script` gives cava a terminal, which is what Ctrl-S works on.
    // pdeathsig: a paused cava would outlive a crashed host.
    command: ["setpriv", "--pdeathsig", "KILL", "script", "-qefc", "exec cava -p \"$CAVA_CONF\"", "/dev/null"]
    // SHELL: script runs the line with the user's own shell otherwise.
    environment: ({ SHELL: "/bin/sh", CAVA_CONF: decodeURIComponent(Qt.resolvedUrl("cava.conf").toString().replace("file://", "")) })
    stdinEnabled: true
    stdout: SplitParser { onRead: data => root.levels = data.split(";") }
  }
}
