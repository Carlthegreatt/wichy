import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Picks the look. Widget.qml follows settings.json.
Flow {
  id: root

  spacing: Style.space(4)

  FileView {
    id: settingsFile
    path: decodeURIComponent(Qt.resolvedUrl("settings.json").toString().replace("file://", ""))
    blockLoading: true
    printErrors: false // absent until the first change

    JsonAdapter {
      id: settings
      property string look: "glass"
    }
  }

  Repeater {
    model: ["glass", "classic", "cover", "vinyl", "cassette"] // as in Widget.qml

    Button {
      required property string modelData
      text: modelData[0].toUpperCase() + modelData.slice(1)
      selected: settings.look === modelData
      bordered: true
      focusable: true
      fontSize: Style.font.bodySmall
      horizontalPadding: Style.space(4)
      verticalPadding: Style.space(4)
      foreground: Commons.Color.popups.text
      Accessible.role: Accessible.RadioButton
      Accessible.name: text
      Accessible.checked: selected
      Accessible.onPressAction: clicked()
      onClicked: {
        settings.look = modelData
        settingsFile.writeAdapter()
      }
    }
  }
}
