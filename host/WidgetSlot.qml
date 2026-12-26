import QtQuick
import qs.Commons
import qs.Commons as Commons

// One widget: its folder's Widget.qml, on a card unless its widget.json says otherwise.
Item {
  id: slot

  required property var info // from `wichy list`: folder, card and missing are used here
  readonly property bool card: info.card !== false
  readonly property var missing: info.missing ?? []
  property real fixedHeight: 0 // set by the user, 0 lets the widget pick
  readonly property bool wantsKeyboard: loader.item !== null && loader.item.wantsKeyboard === true
  readonly property bool failed: loader.status === Loader.Error || missing.length > 0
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
    source: slot.missing.length ? "" : Util.fileUrl(slot.info.folder + "/Widget.qml")
    onLoaded: slot.fills = "fixedHeight" in item
  }

  Text {
    id: error
    x: slot.padding
    y: slot.padding
    width: loader.width
    visible: slot.failed
    text: !slot.missing.length ? slot.info.folder.split("/").pop() + " did not load. Run: wichy preview"
      : slot.info.name + " needs " + slot.missing.map(need => need.program).join(", ") + ". Install it, then right-click here:\n" + slot.missing.map(need => need.install).join("\n")
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: slot.missing.length ? Commons.Color.popups.text : Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
