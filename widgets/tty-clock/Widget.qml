import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "Screen.js" as Screen

// tty-clock, which must be installed. It runs in a pty; this draws the screen it prints.
Item {
  id: root

  property real fixedHeight: 0
  // Whole pixels, so the blocks stay even. The clock takes up to 85% of the card, whatever its size.
  readonly property int cellWidth: Math.max(1, Math.floor(0.85 * Math.min(width / Screen.COLUMNS, (fixedHeight || Infinity) / (2 * (Screen.ROWS - 2)))))
  readonly property int cellHeight: 2 * cellWidth
  readonly property var grid: Screen.create()
  property var runs: []

  implicitHeight: fixedHeight || (Screen.ROWS - 2) * cellHeight // without the empty first and last row

  Item {
    anchors.centerIn: parent
    width: Screen.COLUMNS * root.cellWidth
    height: Screen.ROWS * root.cellHeight

    Repeater {
      model: root.runs

      Rectangle {
        required property var modelData

        x: modelData.x * root.cellWidth
        y: modelData.y * root.cellHeight
        width: modelData.length * root.cellWidth
        height: root.cellHeight
        color: Commons.Color.accent
      }
    }
  }

  Timer {
    id: restartPause
    interval: 1000
  }

  Process {
    // Off while hidden (a hidden window is null here), and for a moment after it quits.
    running: (root.QsWindow.window?.visible ?? false) && !restartPause.running
    onExited: restartPause.start()
    stdinEnabled: true // an open stdin that stays silent, so script does not see the end of input
    // SHELL: script runs the line with the user's own shell otherwise.
    environment: ({ TERM: "ansi.sys", SHELL: "/bin/sh" }) // the smallest set of escape codes that has colors
    // pdeathsig: tty-clock would outlive a crashed host.
    command: ["setpriv", "--pdeathsig", "KILL", "script", "-qefc", "stty rows " + Screen.ROWS + " cols " + Screen.COLUMNS + "; exec tty-clock -nD", "/dev/null"]
    stdout: SplitParser {
      splitMarker: "\x1b["
      onRead: data => { if (Screen.feed(root.grid, data)) root.runs = Screen.runs(root.grid) }
    }
  }
}
