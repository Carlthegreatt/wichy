import QtQuick
import Quickshell
import qs.Commons as Commons
import qs.Ui

Button {
  text: "Choose pictures"
  bordered: true
  focusable: true
  foreground: Commons.Color.popups.text
  Accessible.role: Accessible.Button
  Accessible.name: text
  Accessible.onPressAction: clicked()
  onClicked: {
    Quickshell.execDetached([Quickshell.env("WICHY"), "edit"]) // closes the editor, which would cover the file chooser
    Quickshell.execDetached(["bash", decodeURIComponent(Qt.resolvedUrl("choose.sh").toString().replace("file://", ""))])
  }
}
