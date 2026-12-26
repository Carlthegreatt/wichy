import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// pipes.sh, which must be installed. It runs in a pty; this draws the few escape codes it prints.
Item {
  id: root

  readonly property real cellWidth: 8
  readonly property real cellHeight: 16
  property int columns: 0
  readonly property int rows: Math.floor(implicitHeight / cellHeight)

  property real fixedHeight: 0 // set by the host once the user picks a height
  implicitHeight: fixedHeight || Style.space(176)
  // The width is negative for a moment when the window shows again; following it would restart pipes.sh.
  onWidthChanged: if (width > 0) columns = Math.floor(width / cellWidth)

  // Hidden on this workspace: pause pipes.sh with the terminal's Ctrl-S, and go on with Ctrl-Q.
  readonly property bool shown: QsWindow.window?.visible ?? false // no window while hidden
  onShownChanged: pipes.write(shown ? "\x11" : "\x13")

  // ANSI colours 0-7. Black would be invisible here, so it is the muted colour.
  readonly property var colorNames: ["muted", "red", "green", "yellow", "blue", "magenta", "cyan", "foreground"]

  // Older themes name their colors color0 to color7 instead, with color8 for muted.
  readonly property var palette: colorNames.map((name, index) => ansiColor(index))
  onPaletteChanged: screenCanvas.requestPaint()

  // Which edges of its cell each pipe piece reaches. Drawn as lines, since font glyphs leave gaps between cells.
  // shortcut: only pipes.sh's default pipe type (-t 0), add the other characters to use another type.
  readonly property var pieces: ({ "┃": "ud", "━": "lr", "┏": "dr", "┓": "dl", "┛": "ul", "┗": "ur" })

  function ansiColor(index) {
    var find = key => new RegExp("^\\s*" + key + "\\s*=\\s*[\"']?(#[0-9a-fA-F]{6})", "m").exec(themeColors.text)
    var match = find(root.colorNames[index]) || find("color" + (index || 8))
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

  Canvas {
    id: screenCanvas
    anchors.centerIn: parent
    width: root.columns * root.cellWidth
    height: root.rows * root.cellHeight

    property int row: 0
    property int column: 0
    property var cells: ({}) // by position

    function clear() {
      cells = {}
      requestPaint()
    }

    // One escape sequence, without its leading "ESC [", and any text after it.
    function feed(sequence) {
      var move = /^(\d+);(\d+)H/.exec(sequence)
      if (move) {
        row = move[1] - 1
        column = move[2] - 1
      }
      var glyph = /^3([0-7])m([^\x1b])/.exec(sequence)
      if (glyph) {
        // The color is looked up when painting, so a theme switch recolors what is drawn.
        cells[row + "," + column] = { x: column, y: row, color: Number(glyph[1]), text: glyph[2] }
        requestPaint()
      }
      if (sequence.indexOf("\x1bc") !== -1) { // pipes.sh resets the terminal when it is full
        clear()
        themeColors.reread() // a theme switch replaces the watched folder
      }
    }

    // Paints every cell each time: hiding the window loses the pixels, and the first paint after it shows is lost too.
    onPaint: {
      var ctx = getContext("2d")
      ctx.clearRect(0, 0, width, height)
      for (var cell of Object.values(cells)) {
        var x = cell.x * root.cellWidth
        var y = cell.y * root.cellHeight
        var edges = root.pieces[cell.text] || ""
        ctx.fillStyle = root.palette[cell.color]
        if (edges.includes("l")) ctx.fillRect(x, y + 7, 5, 2)
        if (edges.includes("r")) ctx.fillRect(x + 3, y + 7, 5, 2)
        if (edges.includes("u")) ctx.fillRect(x + 3, y, 2, 9)
        if (edges.includes("d")) ctx.fillRect(x + 3, y + 7, 2, 9)
      }
    }
  }

  Timer {
    id: startTimer
    interval: 1000
    running: root.shown && !pipes.running
    onTriggered: {
      screenCanvas.clear()
      pipes.running = true
    }
  }

  Process {
    id: pipes
    // A new size (the text size loads late, or changes) needs a new terminal.
    onCommandChanged: running = false
    // An open stdin that stays silent: pipes.sh quits on any key or end of input.
    stdinEnabled: true
    // LC_ALL: without UTF-8, bash cuts pipes.sh's line characters into single bytes.
    // SHELL: script runs the line with the user's own shell otherwise.
    environment: ({ TERM: "xterm-256color", LC_ALL: "C.UTF-8", SHELL: "/bin/sh" })
    // pdeathsig: a paused pipes.sh would outlive a crashed host.
    command: ["setpriv", "--pdeathsig", "KILL", "script", "-qefc", "stty rows " + root.rows + " cols " + root.columns + "; exec pipes.sh -f 20 -R", "/dev/null"]
    stdout: SplitParser {
      splitMarker: "\x1b["
      onRead: data => screenCanvas.feed(data)
    }
  }
}
