import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// A split-flap clock in the theme's colors.
Item {
  id: root

  readonly property var prefs: file.values
  readonly property int step: prefs.showSeconds ? 1000 : 60000 // ms
  readonly property bool onScreen: QsWindow.window?.visible === true
  property date time: new Date()

  // Not SystemClock, which spins through the hour that daylight saving repeats.
  // shortcut: after a suspend the old time stays for up to one step, resync on resume if that matters.
  function tick() {
    time = new Date()
    timer.interval = step - time.getTime() % step
    if (onScreen) timer.restart()
    else timer.stop()
  }

  implicitHeight: Math.ceil(width / (clock.cards + (clock.cards - 1) * clock.gap) / 0.96) // FlipClock fills 96% of its height
  onStepChanged: tick()
  onOnScreenChanged: tick()
  Component.onCompleted: tick()

  Timer { id: timer; onTriggered: root.tick() }

  Prefs { id: file }

  FlipClock {
    id: clock
    anchors.fill: parent
    time: root.time
    settings: ({ use24Hour: root.prefs.use24Hour, showSeconds: root.prefs.showSeconds, showPeriod: root.prefs.showPeriod, font: root.prefs.font, screenPercent: 100 })
    color: "transparent"
    digitScale: 0.76
    digitGap: 0.16
    cardRadius: Style.cornerRadius
    hingeGap: 2
    colors: ({
      background: "transparent", // the hinge is a clear gap here, not a line
      card: Util.alpha(Commons.Color.popups.background, 0.6),
      digits: Commons.Color.popups.text
    })
  }
}
