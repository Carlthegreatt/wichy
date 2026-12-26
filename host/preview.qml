import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

// Draws one widget in a corner for a moment and saves a picture of it. Used by `widgets preview`.
PanelWindow {
  anchors { bottom: true; left: true }
  implicitWidth: Style.space(300)
  implicitHeight: Math.max(1, slot.implicitHeight)
  exclusiveZone: 0
  color: "transparent"
  WlrLayershell.namespace: "carl-widgets-preview"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  WidgetSlot {
    id: slot
    width: parent.width
    height: implicitHeight
    folder: Quickshell.env("WIDGET_FOLDER")
    card: Quickshell.env("WIDGET_CARD") !== "false"
  }

  Timer {
    interval: 2500 // long enough for a first command or file to come in
    running: true
    onTriggered: {
      if (slot.failed || !slot.grabToImage(result => { result.saveToFile(Quickshell.env("WIDGET_OUT")); Qt.quit() })) Qt.quit()
    }
  }
}
