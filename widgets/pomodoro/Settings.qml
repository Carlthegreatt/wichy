import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The timer's settings. Widget.qml follows settings.json.
Column {
  id: root

  function set(key, value) {
    store.values[key] = value
    store.writeAdapter()
  }

  spacing: Style.space(8)

  Prefs { id: store }

  component Option: Item {
    id: option
    property string label
    default property alias control: slot.data

    width: root.width
    height: slot.childrenRect.height

    Text {
      anchors { left: parent.left; right: slot.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
      text: option.label
      elide: Text.ElideRight
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    Item {
      id: slot
      anchors { right: parent.right; top: parent.top }
      width: childrenRect.width
      height: childrenRect.height
    }
  }

  Repeater {
    model: [{ key: "focus", label: "Focus, minutes", max: 99 }, { key: "shortBreak", label: "Short break, minutes", max: 99 },
      { key: "longBreak", label: "Long break, minutes", max: 99 }, { key: "rounds", label: "Rounds to a long break", max: 12 }]

    Option {
      id: number
      required property var modelData
      label: modelData.label

      NumberField {
        fieldWidth: Style.space(64)
        from: 1
        to: number.modelData.max
        value: store.values[number.modelData.key]
        foreground: Commons.Color.popups.text
        Component.onCompleted: {
          field.live = true // saves while typing, as closing the editor does not end the edit. onModified skips those changes
          field.valueChanged.connect(() => root.set(number.modelData.key, field.value))
          field.Accessible.name = number.modelData.label
        }
      }
    }
  }

  Repeater {
    model: [{ key: "autoStart", label: "Start the next by itself" }, { key: "sound", label: "Sounds" }]

    Option {
      id: choice
      required property var modelData
      label: modelData.label

      ToggleSwitch {
        checked: store.values[choice.modelData.key]
        foreground: Commons.Color.popups.text
        Accessible.role: Accessible.CheckBox
        Accessible.name: choice.modelData.label
        Accessible.checked: checked
        onToggled: root.set(choice.modelData.key, !checked)
      }
    }
  }
}
