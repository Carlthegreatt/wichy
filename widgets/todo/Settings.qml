import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "TodoModel.js" as TodoModel

// The todo list's settings. Widget.qml follows settings.json and the task file.
Column {
  id: root

  readonly property bool showCompleted: settings.showCompleted
  property var doc: TodoModel.emptyDoc()
  readonly property int completedCount: TodoModel.completedCount(doc)

  // The bar plugin's entry, or null when it is not on the bar.
  readonly property var barEntry: {
    try {
      return [].concat(...Object.values(JSON.parse(shellConfig.text).bar.layout)).find(entry => entry.id === "carl.todo") ?? null
    } catch (error) {
      return null
    }
  }
  readonly property bool hasBarEntry: barEntry !== null
  readonly property bool showBarIcon: barEntry?.showBarIcon !== false

  function set(key, value) {
    if (key === "showBarIcon") {
      Quickshell.execDetached(["omarchy", "bar", "set", "carl.todo", key, String(value), "--json"])
      return
    }
    settings[key] = value
    settingsFile.writeAdapter()
  }

  spacing: Style.space(8)

  WatchedFile {
    id: shellConfig
    path: Quickshell.env("HOME") + "/.config/omarchy/shell.json"
  }

  FileView {
    id: settingsFile
    path: decodeURIComponent(Qt.resolvedUrl("settings.json").toString().replace("file://", ""))
    blockLoading: true
    printErrors: false // absent until the first change

    JsonAdapter {
      id: settings
      property bool showCompleted: false
    }
  }

  FileView {
    id: storeFile
    path: Quickshell.env("HOME") + "/.local/state/omarchy/carl.todo.json"
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.doc = TodoModel.parseDoc(text())
    onFileChanged: reload()
  }

  Repeater {
    model: [{ key: "showCompleted", label: "Show completed" }]
      .concat(root.hasBarEntry ? [{ key: "showBarIcon", label: "Show icon in the bar" }] : [])

    Item {
      id: option
      required property var modelData
      width: parent.width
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
        checked: root[option.modelData.key]
        foreground: Commons.Color.popups.text
        Accessible.role: Accessible.CheckBox
        Accessible.name: option.modelData.label
        Accessible.checked: checked
        onToggled: root.set(option.modelData.key, !checked)
      }
    }
  }

  Button {
    width: parent.width
    text: "Clear completed (" + root.completedCount + ")"
    enabled: root.completedCount > 0
    foreground: Commons.Color.popups.text
    onClicked: {
      root.doc = TodoModel.clearCompleted(root.doc)
      storeFile.setText(TodoModel.serializeDoc(root.doc))
    }
  }
}
