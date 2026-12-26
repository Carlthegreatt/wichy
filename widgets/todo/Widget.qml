import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "TodoModel.js" as TodoModel

// The todo list.
Column {
  id: root

  property real fixedHeight: 0 // set by the host once the user picks a height
  property bool adding: false
  readonly property bool wantsKeyboard: adding

  readonly property var tasks: TodoModel.visibleTasks(store.doc, store.options?.showCompleted === true)

  spacing: Style.space(8)
  onAddingChanged: {
    if (adding) addField.forceActiveFocus()
    else addField.text = ""
  }

  TaskFile { id: store }

  Item {
    width: parent.width
    height: addButton.implicitHeight

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: "TASKS · " + TodoModel.pendingCount(store.doc)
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
    onAccepted: if (store.change(doc => TodoModel.addTask(doc, text, Date.now()))) text = ""
    Keys.onEscapePressed: root.adding = false
  }

  ListView {
    id: list
    width: parent.width
    height: root.fixedHeight > 0 && count > 0 ? Math.max(Style.space(30), root.fixedHeight - y) : Math.min(contentHeight, Style.space(400) - y)
    clip: true
    spacing: Style.space(2)
    boundsBehavior: Flickable.StopAtBounds

    // A new model starts at the top; checking off a task far down must not.
    function show() {
      var scrolled = contentY - originY
      model = root.tasks
      forceLayout()
      contentY = originY + Math.max(0, Math.min(scrolled, contentHeight - height))
    }
    Component.onCompleted: show()
    Connections {
      target: root
      function onTasksChanged() { list.show() }
    }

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
        var id = row.modelData.id, done = !row.modelData.done
        store.change(doc => TodoModel.setDone(doc, id, done, Date.now()))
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
    visible: root.tasks.length === 0 || store.problem !== ""
    width: parent.width
    text: store.problem || "All clear."
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: store.problem ? Commons.Color.urgent : Util.alpha(Commons.Color.popups.text, 0.7)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
