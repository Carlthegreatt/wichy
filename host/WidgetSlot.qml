import QtQuick
import qs.Commons
import qs.Commons as Commons

// One widget: its folder's Widget.qml, on a card unless its widget.json says otherwise.
Item {
  id: slot

  required property string folder
  property bool card: true
  property real fixedHeight: 0 // set by the user, 0 lets the widget pick
  readonly property bool wantsKeyboard: loader.item !== null && loader.item.wantsKeyboard === true
  readonly property bool failed: loader.status === Loader.Error
  readonly property real padding: card || failed ? Style.space(12) : 0

  property bool fills: false // whether the widget declares fixedHeight, so can fill a height it did not pick
  readonly property bool fixed: fills && fixedHeight > 0

  implicitHeight: Math.max(fixed ? fixedHeight : 0, (failed ? error.implicitHeight : loader.height) + 2 * padding)

  Binding {
    target: loader.item
    when: slot.fixed
    property: "fixedHeight"
    value: slot.fixedHeight - 2 * slot.padding
  }

  Rectangle {
    anchors.fill: parent
    visible: slot.card || slot.failed
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.popups.background, 0.6)
  }

  Loader {
    id: loader
    x: slot.padding
    y: slot.padding
    width: slot.width - 2 * slot.padding
    source: Util.fileUrl(slot.folder + "/Widget.qml")
    onLoaded: slot.fills = "fixedHeight" in item
  }

  Text {
    id: error
    x: slot.padding
    y: slot.padding
    width: loader.width
    visible: slot.failed
    text: slot.folder.split("/").pop() + " did not load. Run: widgets preview"
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
