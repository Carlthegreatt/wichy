import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// A split-flap clock in the theme's colors. Its font and time format come from the
// Flip Clock screensaver's preferences, when that plugin is installed.
Item {
  implicitHeight: Math.ceil(width / (clock.cards + (clock.cards - 1) * clock.gap) / 0.96) // FlipClock fills 96% of its height

  SystemClock { id: now; precision: prefs.showSeconds ? SystemClock.Seconds : SystemClock.Minutes }

  FileView {
    path: Quickshell.env("HOME") + "/.config/omarchy/flip-clock.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()

    JsonAdapter {
      id: prefs
      property bool use24Hour: false
      property bool showSeconds: false
      property bool showPeriod: true
      property string font: "Adwaita Sans"
    }
  }

  FlipClock {
    id: clock
    anchors.fill: parent
    time: now.date
    settings: ({ use24Hour: prefs.use24Hour, showSeconds: prefs.showSeconds, showPeriod: prefs.showPeriod, font: prefs.font, screenPercent: 100 })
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
