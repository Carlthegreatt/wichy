import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The flip clock's settings. Widget.qml follows settings.json.
Column {
  id: root

  spacing: Style.space(8)

  Prefs { id: prefs }

  Repeater {
    // Hidden rather than left out: a changing model would destroy the switch halfway through its click.
    model: [{ key: "use24Hour", label: "24-hour time" }, { key: "showSeconds", label: "Show seconds" }, { key: "showPeriod", label: "Show AM/PM" }]

    Item {
      id: option
      required property var modelData
      visible: modelData.key !== "showPeriod" || !prefs.values.use24Hour
      width: root.width
      height: optionSwitch.implicitHeight

      Text {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: option.modelData.label
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      ToggleSwitch {
        id: optionSwitch
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        checked: prefs.values[option.modelData.key]
        foreground: Commons.Color.popups.text
        Accessible.role: Accessible.CheckBox
        Accessible.name: option.modelData.label
        Accessible.checked: checked
        onToggled: {
          prefs.values[option.modelData.key] = !checked
          prefs.writeAdapter()
        }
      }
    }
  }
}
