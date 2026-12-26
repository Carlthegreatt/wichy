import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "TodoModel.js" as TodoModel

// The todo list. It shares its tasks with the carl.todo bar plugin, when that is installed.
Column {
  id: root

  property real fixedHeight: 0 // set by the host once the user picks a height
  property bool adding: false
  readonly property bool wantsKeyboard: adding

  property var doc: TodoModel.emptyDoc()
  readonly property bool showCompleted: settings.showCompleted
  readonly property var tasks: TodoModel.visibleTasks(doc, showCompleted)

  function save(doc) {
    root.doc = doc
    storeFile.setText(TodoModel.serializeDoc(doc))
  }

  spacing: Style.space(8)
  onAddingChanged: {
    if (adding) addField.forceActiveFocus()
    else addField.text = ""
  }

  FileView {
    path: Qt.resolvedUrl("settings.json").toString().replace("file://", "")
    watchChanges: true
    printErrors: false // absent until the first change
    onFileChanged: reload()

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
    onLoadFailed: root.doc = TodoModel.emptyDoc()
    onFileChanged: reload()
  }

  Item {
    width: parent.width
    height: addButton.implicitHeight

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: "TASKS · " + TodoModel.pendingCount(root.doc)
      textFormat: Text.PlainText
      color: Util.alpha(Commons.Color.popups.text, 0.7)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
      font.letterSpacing: 1
      font.bold: true
    }

    PanelActionButton {
      id: addButton
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      iconText: root.adding ? "󰅖" : "󰐕"
      foreground: Commons.Color.popups.text
      Accessible.role: Accessible.Button
      Accessible.name: root.adding ? "Stop adding" : "Add a task"
      onClicked: root.adding = !root.adding
    }
  }

  TextField {
    id: addField
    visible: root.adding
    width: parent.width
    placeholderText: "Add a task…"
    foreground: Commons.Color.popups.text
    font.capitalization: Font.AllUppercase

    // Stays open, so several tasks can be typed in a row.
    onAccepted: {
      var next = TodoModel.addTask(root.doc, text, Date.now())
      if (next === null) return
      root.save(next)
      text = ""
    }
    Keys.onEscapePressed: root.adding = false
  }

  ListView {
    id: list
    width: parent.width
    height: root.fixedHeight > 0 && count > 0 ? Math.max(Style.space(30), root.fixedHeight - y) : Math.min(contentHeight, Style.space(400))
    clip: true
    spacing: Style.space(2)
    boundsBehavior: Flickable.StopAtBounds
    model: root.tasks

    delegate: Rectangle {
      id: row
      required property var modelData

      width: list.width
      height: label.implicitHeight + Style.space(8)
      radius: Style.cornerRadius
      color: hover.hovered ? Style.hoverFillFor(Commons.Color.popups.text, Commons.Color.accent) : "transparent"

      Accessible.role: Accessible.CheckBox
      Accessible.name: row.modelData.text
      Accessible.checked: row.modelData.done
      Accessible.onPressAction: row.toggle()

      function toggle() {
        root.save(TodoModel.toggleTask(root.doc, row.modelData.id, Date.now()))
      }

      HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
      TapHandler { onTapped: row.toggle() }

      Text {
        id: box
        anchors { left: parent.left; leftMargin: Style.space(4); top: label.top }
        text: row.modelData.done !== hover.hovered ? "󰄲" : "󰄱"
        color: Util.alpha(Commons.Color.popups.text, 0.7)
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        id: label
        anchors { left: box.right; right: parent.right; verticalCenter: parent.verticalCenter }
        anchors { leftMargin: Style.space(8); rightMargin: Style.space(4) }
        text: row.modelData.text
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        color: Util.alpha(Commons.Color.popups.text, row.modelData.done ? 0.5 : 1)
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.capitalization: Font.AllUppercase
        font.strikeout: row.modelData.done
      }
    }
  }

  Text {
    visible: root.tasks.length === 0
    text: "All clear."
    color: Util.alpha(Commons.Color.popups.text, 0.7)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
