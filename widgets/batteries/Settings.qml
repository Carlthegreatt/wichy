import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The percentage, and which devices show. Widget.qml follows settings.json.
Column {
  id: root

  function toggle(key) {
    var values = store.values
    if (key === "") values.showPercentage = !values.showPercentage
    else values.hidden = values.hidden.includes(key) ? values.hidden.filter(hidden => hidden !== key) : [...values.hidden, key]
    store.writeAdapter()
  }

  spacing: Style.space(8)

  Batteries { id: store }

  Repeater {
    model: 1 + store.batteries.length // a count, as a new array would cut a click short when a charge changes

    Item {
      id: option
      required property int index
      readonly property string key: index ? store.batteries[index - 1]?.key ?? "" : ""
      readonly property string label: index ? store.batteries[index - 1]?.name ?? "" : "Show percentage"

      width: root.width
      height: optionSwitch.implicitHeight

      Text {
        anchors { left: parent.left; right: optionSwitch.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
        text: option.label
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      ToggleSwitch {
        id: optionSwitch
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        checked: option.index ? !store.values.hidden.includes(option.key) : store.values.showPercentage
        foreground: Commons.Color.popups.text
        Accessible.role: Accessible.CheckBox
        Accessible.name: option.label
        Accessible.checked: checked
        onToggled: root.toggle(option.key)
      }
    }
  }
}
