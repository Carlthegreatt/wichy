import QtQuick
import Quickshell
import Quickshell.Io

// settings.json, shared by the clock and its settings. `font` is only set by hand.
FileView {
  id: file

  readonly property alias values: adapter

  path: Quickshell.env("WICHY_STORE") + "/flip-clock/settings.json"
  blockLoading: true
  blockWrites: true
  atomicWrites: true
  watchChanges: true
  printErrors: false // absent until the first change
  onFileChanged: reload()

  JsonAdapter {
    id: adapter
    property bool use24Hour: !/ap/i.test(Qt.locale().timeFormat(Locale.ShortFormat))
    property bool showSeconds: false
    property bool showPeriod: true
    property string font: "Adwaita Sans"
  }
}
