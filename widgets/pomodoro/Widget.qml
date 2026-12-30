import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Pomodoro.js" as Pomodoro

// A clock and a pomodoro timer with tty-clock's digits.
Column {
  id: root

  property real fixedHeight: 0 // set by the host once the user picks a height
  property var timer: Pomodoro.fresh()
  property string problem: ""
  property date now: new Date()
  readonly property var prefs: store.values
  readonly property bool running: timer.endsAt > 0
  readonly property bool clock: timer.clock === true
  readonly property var timerDigits: Pomodoro.digits(Pomodoro.remaining(timer, prefs, now.getTime()))
  readonly property var digits: clock ? Pomodoro.clockDigits(now) : timerDigits
  readonly property color ink: clock || running ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, 0.5)
  readonly property string spoken: digits[0] + "" + digits[1] + ":" + digits[2] + digits[3] + (clock ? "" : running ? " left" : " left, not running")
  property var fullScreen: null // the monitor that shows only the time, if any
  readonly property bool shown: fullScreen !== null || (QsWindow.window?.visible ?? false)

  spacing: Style.space(10)
  onShownChanged: tick()
  Component.onCompleted: {
    read()
    tick()
  }

  // What is on disk, or null when it must not be written over.
  function read() {
    file.error = -1
    file.reload()
    var text = file.text() // before looking at the error, which is only set by this
    var saved = file.error === FileViewError.FileNotFound ? Pomodoro.fresh() : file.error === -1 ? Pomodoro.parse(text) : null
    problem = saved ? "" : "Can't read " + file.path
    if (saved) timer = saved
    return saved
  }

  // Starts from the file, since every monitor runs its own copy. Returns whether anything changed.
  function change(edit) {
    var saved = read()
    var next = saved && edit(saved)
    if (next === saved) return false
    file.saved = true
    file.setText(JSON.stringify(next) + "\n")
    file.waitForJob()
    if (file.saved) timer = next
    else problem = "Can't save " + file.path
    return file.saved
  }

  function press(edit) {
    var was = running
    change(saved => edit(saved, prefs, Date.now()))
    if (running !== was) play(running ? "device-added" : "device-removed")
    tick()
  }

  // One of the freedesktop sound theme's, which Omarchy comes with.
  function play(sound) {
    if (prefs.sound) Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/" + sound + ".oga"])
  }

  // While in view, each second with a running timer and else each minute. While hidden only a running timer goes on, for its alarm: at the end, and each minute
  // in case the computer slept.
  function tick() {
    now = new Date()
    var time = now.getTime()
    var day = Qt.formatDate(now, "yyyy-MM-dd")
    if (running && time >= timer.endsAt && change(saved => Pomodoro.finish(saved, prefs, time, day))) announce()
    var left = timer.endsAt - time
    // shortcut: after a suspend the clock is behind for up to a minute, resync on resume if that matters.
    ticker.interval = left <= 0 ? 60000 - time % 60000 : shown ? left % 1000 || 1000 : Math.min(left, 60000)
    if (running || shown) ticker.restart()
    else ticker.stop()
  }

  function announce() {
    var length = Math.round(Pomodoro.remaining(timer, prefs, now.getTime()) / 60000) + " min"
    Quickshell.execDetached(["omarchy-notification-send", "-g", "󰔛", "-u", "normal", timer.phase === "focus" ? "Break is over" : "Focus session done",
      Pomodoro.NAMES[timer.phase] + ", " + length + (running ? ", has started" : " is next")])
    play(timer.phase === "focus" ? "alarm-clock-elapsed" : "complete") // the end of a break is the easier one to miss
  }

  // Only the clock shows until the pointer is on the widget. The rest fades but keeps its room, so nothing moves.
  HoverHandler { id: hover }

  Timer { id: ticker; onTriggered: root.tick() }

  Prefs { id: store }

  component Extra: Item {
    width: parent.width
    opacity: hover.hovered ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(150) } }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Util.alpha(Commons.Color.popups.text, 0.7)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  component Action: PanelActionButton {
    foreground: Commons.Color.popups.text
    Accessible.role: Accessible.Button
    Accessible.onPressAction: clicked()
  }

  Extra {
    id: header
    height: views.implicitHeight

    Label {
      id: phase
      anchors { left: parent.left; right: rounds.left; rightMargin: Style.space(4); verticalCenter: parent.verticalCenter }
      text: !root.clock ? Pomodoro.NAMES[root.timer.phase] : !root.running ? ""
        : Pomodoro.NAMES[root.timer.phase] + " " + root.timerDigits.slice(0, 2).join("") + ":" + root.timerDigits.slice(2).join("")
      elide: Text.ElideRight
    }
    Label {
      id: rounds
      anchors { right: views.left; rightMargin: Style.space(4); verticalCenter: parent.verticalCenter }
      text: root.clock || header.width < Style.space(170) ? "" : Math.min(root.prefs.rounds, root.timer.round + (root.timer.phase === "focus" ? 1 : 0)) + "/" + root.prefs.rounds
      Accessible.role: Accessible.StaticText
      Accessible.name: "Round " + text
      Accessible.ignored: text === ""
    }
    Row {
      id: views
      anchors.right: parent.right
      spacing: Style.space(2)

      Action {
        iconText: root.clock ? "󰔛" : "󰥔"
        Accessible.name: root.clock ? "Show the pomodoro timer" : "Show the clock"
        onClicked: root.press(Pomodoro.toggleClock)
      }
      Action {
        iconText: "󰊓"
        Accessible.name: "Full screen"
        onClicked: root.fullScreen = root.QsWindow.window.screen
      }
    }
  }

  Item {
    id: face
    readonly property real room: root.fixedHeight - header.height - footer.height - 2 * root.spacing
    // Sized as the tty-clock widget: whole pixels, so the blocks stay even, in 85% of a terminal of 35 columns.
    readonly property int cell: Math.max(1, Math.floor(0.85 * Math.min(width / 35, root.fixedHeight ? room / 10 : Infinity)))

    width: parent.width
    height: Math.max(root.fixedHeight ? room : 0, 10 * cell, message.visible ? message.implicitHeight : 0)
    Accessible.role: Accessible.StaticText
    Accessible.name: root.spoken

    Digits {
      visible: root.problem === ""
      digits: root.digits
      cell: face.cell
      ink: root.ink
    }

    Label {
      id: message
      visible: root.problem !== ""
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      text: root.problem
      wrapMode: Text.Wrap
      color: Commons.Color.urgent
    }
  }

  Extra {
    id: footer
    height: actions.implicitHeight

    Label {
      visible: !root.clock
      anchors { left: parent.left; right: actions.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
      text: Pomodoro.today(root.timer, Qt.formatDate(root.now, "yyyy-MM-dd")) + " today"
      elide: Text.ElideRight
    }

    Row {
      id: actions
      visible: !root.clock
      anchors.right: parent.right
      spacing: Style.space(2)

      Action {
        iconText: "󰑓"
        Accessible.name: "Reset, twice to start over at round 1"
        onClicked: root.press(Pomodoro.reset)
      }
      Action {
        iconText: root.running ? "󰏤" : "󰐊"
        Accessible.name: root.running ? "Pause" : "Start"
        onClicked: root.press(Pomodoro.toggle)
      }
      Action {
        iconText: "󰒭"
        Accessible.name: "Skip to the next"
        onClicked: root.press(Pomodoro.skip)
      }
    }
  }

  // Only the time, on the whole monitor, until Esc or a click.
  LazyLoader {
    active: root.fullScreen !== null

    PanelWindow {
      screen: root.fullScreen
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      color: Util.alpha(Commons.Color.popups.background, 1)
      WlrLayershell.namespace: "wichy-pomodoro"
      WlrLayershell.layer: WlrLayer.Top // over the bar and the dock, under notifications
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

      MouseArea {
        id: stage
        anchors.fill: parent
        focus: true
        cursorShape: Qt.BlankCursor
        Accessible.role: Accessible.Button
        Accessible.name: root.spoken
        Accessible.description: "Leaves full screen"
        Accessible.onPressAction: root.fullScreen = null
        onClicked: root.fullScreen = null
        Keys.onEscapePressed: root.fullScreen = null

        Digits {
          digits: root.digits
          cell: Math.max(1, Math.floor(0.85 * Math.min(stage.width / 35, stage.height / 10)))
          ink: root.ink
        }
      }
    }
  }

  FileView {
    id: file
    property int error: -1
    property bool saved: true
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/wichy/pomodoro.json"
    preload: false
    blockAllReads: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    onLoadFailed: code => error = code
    onSaveFailed: saved = false
  }

  // Follows the copies on other monitors. A file in a missing folder is not watched, so make that first.
  FileView {
    id: watcher
    path: file.path
    preload: false
    watchChanges: true
    printErrors: false
    onFileChanged: {
      reload()
      root.read()
      root.tick()
    }
  }
  Process {
    running: true
    command: ["mkdir", "-p", file.path.slice(0, file.path.lastIndexOf("/"))]
    onExited: watcher.reload()
  }
}
