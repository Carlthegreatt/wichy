import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Layout.js" as Layout

// Edit mode: a frame over each widget to drag or remove, and a panel to add or create others.
PanelWindow {
  id: editor

  required property var host
  readonly property var metrics: ({ width: width, height: height, column: host.column, gap: host.gap, margin: host.margin })
  readonly property var places: Layout.place(host.stacks, host.heights, metrics)
  readonly property var addable: host.installed.filter(widget => !host.stacks.some(stack => stack.widgets.includes(widget.id)))
  property var drag: null // { id, x, y } of the widget being dragged
  property string settingsFor: "" // id of the widget whose settings are open
  readonly property var target: drag ? Layout.target(host.stacks, host.heights, metrics, drag.id, drag.x, drag.y) : null

  component SceneDrag: DragHandler {
    target: null
    readonly property point moved: Qt.point(centroid.scenePosition.x - centroid.scenePressPosition.x, centroid.scenePosition.y - centroid.scenePressPosition.y)
  }

  function create() {
    var idea = ideaField.text.trim()
    if (!idea) return
    var guide = Quickshell.env("WICHY").replace(/wichy$/, "AUTHORING.md")
    Quickshell.execDetached(["omarchy", "agent", "prompt",
      "Make me a Wichy widget for my Omarchy wallpaper: " + idea + "\n\nRead " + guide + " first and follow it."])
    host.editing = false
  }

  // The same usable area as the widgets' windows, so positions match.
  anchors { top: true; bottom: true; left: true; right: true }
  exclusiveZone: 0
  color: Util.alpha("#000000", 0.35)
  WlrLayershell.namespace: "wichy-editor"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  Item {
    anchors.fill: parent
    focus: true
    Keys.onEscapePressed: editor.host.editing = false

    // A click on a widget or the panel reaches this too, so look at what is there.
    TapHandler { onTapped: point => { if (!parent.childAt(point.position.x, point.position.y)) editor.host.editing = false } }

    // Where the dragged widget would join a stack.
    Rectangle {
      visible: editor.target !== null && editor.target.stack !== undefined
      x: editor.target ? editor.target.x : 0
      y: editor.target ? editor.target.y - 2 : 0
      width: editor.target?.width ?? 0
      height: 4
      radius: 2
      color: Commons.Color.accent
      z: 2
    }

    // What the dragged widget is lined up with, however far away.
    Rectangle {
      visible: (editor.target?.guideX ?? null) !== null
      x: Math.min(editor.target?.guideX ?? 0, parent.width - 1)
      width: 1
      height: parent.height
      color: Commons.Color.accent
      z: 2
    }
    Rectangle {
      visible: (editor.target?.guideY ?? null) !== null
      y: Math.min(editor.target?.guideY ?? 0, parent.height - 1)
      width: parent.width
      height: 1
      color: Commons.Color.accent
      z: 2
    }

    Repeater {
      // Keeps a frame, and the drag on it, while sizes change under it.
      model: ScriptModel { values: editor.places.map(place => place.id).filter(id => editor.host.info(id)) }

      Rectangle {
        id: frame
        required property string modelData
        readonly property var place: editor.places.find(place => place.id === modelData) ?? { x: 0, y: 0, width: 0, height: 0 }
        readonly property bool dragged: editor.drag !== null && editor.drag.id === modelData
        readonly property bool configured: editor.settingsFor === modelData
        readonly property string name: editor.host.info(modelData)?.name ?? modelData

        // Dragged on its own it shows where it lands, over a stack it follows the pointer.
        readonly property var spot: !dragged || !editor.target ? place : editor.target.stack === undefined ? editor.target : editor.drag

        x: spot.x
        y: spot.y
        z: dragged ? 1 : 0
        width: place.width
        height: Math.max(place.height, Style.space(40))
        radius: Style.cornerRadius
        color: Util.alpha(Commons.Color.popups.background, dragged ? 0.85 : configured ? 0 : 0.55) // clear, to see the settings work
        border { width: 2; color: dragged || hover.hovered ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, 0.4) }

        HoverHandler { id: hover; cursorShape: Qt.SizeAllCursor }

        SceneDrag {
          grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.ApprovesTakeOverByAnything // never from the resize handle
          onMovedChanged: if (active) editor.drag = { id: frame.modelData, x: frame.place.x + moved.x, y: frame.place.y + moved.y }
          onActiveChanged: {
            if (active || !editor.drag) return
            var drag = editor.drag
            editor.drag = null
            editor.host.save(Layout.drop(editor.host.stacks, editor.host.heights, editor.metrics, drag.id, drag.x, drag.y))
          }
        }

        Text {
          anchors.centerIn: parent
          visible: !frame.configured
          text: frame.name
          textFormat: Text.PlainText
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.title
          font.bold: true
        }

        PanelActionButton {
          anchors { top: parent.top; right: resetButton.visible ? resetButton.left : removeButton.left; topMargin: Style.space(6) }
          visible: !frame.configured && editor.host.info(frame.modelData)?.settings === true
          iconText: "󰒓"
          tooltipText: "Settings"
          foreground: Commons.Color.popups.text
          Accessible.role: Accessible.Button
          Accessible.name: "Settings for " + frame.name
          onClicked: editor.settingsFor = frame.modelData
        }

        PanelActionButton {
          id: resetButton
          anchors { top: parent.top; right: removeButton.left; topMargin: Style.space(6) }
          visible: !frame.configured && (editor.host.stacks[frame.place.stack]?.width > 0 || editor.host.rules.fixedHeights[frame.modelData] > 0)
          iconText: "󰕌"
          tooltipText: "Default size"
          foreground: Commons.Color.popups.text
          Accessible.role: Accessible.Button
          Accessible.name: "Default size for " + frame.name
          onClicked: {
            var next = Layout.resetSize(editor.host.stacks, editor.host.rules, frame.modelData)
            editor.host.save(next.stacks, next.rules)
          }
        }

        PanelActionButton {
          id: removeButton
          visible: !frame.configured
          anchors { top: parent.top; right: parent.right; margins: Style.space(6) }
          iconText: "󰅖"
          tooltipText: "Remove"
          foreground: Commons.Color.popups.text
          hoverColor: Commons.Color.urgent
          Accessible.role: Accessible.Button
          Accessible.name: "Remove " + frame.name
          onClicked: editor.host.save(Layout.remove(editor.host.stacks, frame.modelData))
        }

        // The resize handle, on the corner that is free to move.
        Item {
          readonly property bool onLeft: frame.place.edge === "right"
          x: onLeft ? 0 : parent.width - width
          y: parent.height - height
          width: Style.space(28)
          height: width

          Rectangle {
            x: parent.onLeft ? 0 : parent.width - width
            y: parent.height - height
            width: Style.space(14)
            height: width
            radius: Style.space(3)
            color: resizer.active || corner.hovered ? Commons.Color.accent : Commons.Color.popups.text
          }

          HoverHandler { id: corner; cursorShape: parent.onLeft ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor }

          SceneDrag {
            id: resizer
            property var start: null
            Component.onDestruction: if (active) editor.host.save(editor.host.stacks, editor.host.rules) // Esc during a drag
            onActiveChanged: {
              if (active) start = { stacks: editor.host.stacks, rules: editor.host.rules, place: frame.place }
              else editor.host.save(editor.host.stacks, editor.host.rules)
            }
            // The widgets resize along; the file is written on release.
            onMovedChanged: {
              if (!active || !start || editor.host.unreadable) return
              var next = Layout.resize(start.stacks, editor.host.heights, start.rules, editor.metrics, start.place, moved.x, moved.y)
              editor.host.stacks = next.stacks
              editor.host.rules = next.rules
            }
          }
        }
      }
    }

    // The open widget's own settings, beside it so that they stay put when it changes height.
    Rectangle {
      id: settingsCard
      readonly property var place: editor.places.find(place => place.id === editor.settingsFor) ?? null
      visible: place !== null
      x: Math.max(0, Math.min(parent.width - width, !place ? 0 : place.edge === "right" ? place.x - width - editor.host.gap : place.x + place.width + editor.host.gap))
      y: Math.max(0, Math.min(parent.height - height, place?.y ?? 0))
      z: 1
      width: editor.host.column
      height: settingsColumn.implicitHeight + Style.space(24)
      radius: Style.cornerRadius
      color: Util.alpha(Commons.Color.popups.background, 0.92)
      border { width: 1; color: Util.alpha(Commons.Color.popups.text, 0.2) }

      Column {
        id: settingsColumn
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Style.space(12) }
        spacing: Style.space(10)

        Item {
          width: parent.width
          height: closeButton.implicitHeight

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: (editor.host.info(editor.settingsFor)?.name ?? "") + " settings"
            textFormat: Text.PlainText
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }

          PanelActionButton {
            id: closeButton
            anchors.right: parent.right
            iconText: "󰅖"
            tooltipText: "Close"
            foreground: Commons.Color.popups.text
            Accessible.role: Accessible.Button
            Accessible.name: "Close settings"
            onClicked: editor.settingsFor = ""
          }
        }

        Loader {
          width: parent.width
          source: settingsCard.place ? Util.fileUrl(editor.host.info(editor.settingsFor).folder + "/Settings.qml") : ""
        }
      }
    }

    Rectangle {
      anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(100) } // above the dock
      width: Style.space(560)
      height: panel.implicitHeight + Style.space(32)
      radius: Style.cornerRadius
      color: Util.alpha(Commons.Color.popups.background, 0.92)
      border { width: 1; color: Util.alpha(Commons.Color.popups.text, 0.2) }

      Column {
        id: panel
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Style.space(16) }
        spacing: Style.space(12)

        Item {
          width: parent.width
          height: done.implicitHeight

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: editor.host.unreadable ? "layout.json is broken. Fix or delete it to move widgets." : "Drag to move or line up, drag a corner to resize"
            color: editor.host.unreadable ? Commons.Color.urgent : Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          Button {
            id: done
            anchors.right: parent.right
            text: "Done"
            bordered: true
            focusable: true
            foreground: Commons.Color.popups.text
            onClicked: editor.host.editing = false
          }
        }

        Flow {
          width: parent.width
          spacing: Style.space(8)
          visible: editor.addable.length > 0

          Repeater {
            model: editor.addable

            Button {
              required property var modelData
              iconText: "󰐕"
              text: modelData.name
              tooltipText: modelData.description
              bordered: true
              focusable: true
              foreground: Commons.Color.popups.text
              onClicked: editor.host.save(Layout.drop(editor.host.stacks, editor.host.heights, editor.metrics, modelData.id,
                (editor.width - editor.host.column) / 2, editor.height / 4))
            }
          }
        }

        Item {
          width: parent.width
          height: slots.implicitHeight

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Show on workspaces"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          Row {
            id: slots
            anchors.right: parent.right
            spacing: Style.space(4)

            Repeater {
              model: 10

              Button {
                required property int index
                readonly property bool on: !editor.host.rules.hiddenOn.includes(index + 1)
                width: Style.space(32)
                horizontalPadding: 0
                text: String(index + 1)
                selected: on
                opacity: on ? 1 : 0.45
                bordered: true
                focusable: true
                foreground: Commons.Color.popups.text
                Accessible.role: Accessible.CheckBox
                Accessible.name: "Show on workspace " + text
                Accessible.checked: on
                onClicked: editor.host.save(editor.host.stacks, Layout.toggle(editor.host.rules, index + 1))
              }
            }
          }
        }

        Item {
          width: parent.width
          height: hideChoices.implicitHeight

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Hide when a window is open"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          Row {
            id: hideChoices
            anchors.right: parent.right
            spacing: Style.space(4)

            Repeater {
              model: ["always"].concat(Layout.LAYOUTS)

              Button {
                required property string modelData
                readonly property var hideIn: editor.host.rules.hideIn
                readonly property bool on: modelData === "always" ? hideIn.length === Layout.LAYOUTS.length : hideIn.includes(modelData)
                horizontalPadding: Style.space(8)
                text: modelData[0].toUpperCase() + modelData.slice(1)
                selected: on
                opacity: on ? 1 : 0.45
                bordered: true
                focusable: true
                foreground: Commons.Color.popups.text
                Accessible.role: Accessible.CheckBox
                Accessible.name: modelData === "always" ? "Always hide when a window is open" : "Hide when a window is open on " + modelData + " workspaces"
                Accessible.checked: on
                onClicked: editor.host.save(editor.host.stacks, Layout.toggleHide(editor.host.rules, modelData))
              }
            }
          }
        }

        Row {
          width: parent.width
          spacing: Style.space(8)

          TextField {
            id: ideaField
            width: parent.width - createButton.width - parent.spacing
            placeholderText: "Describe a new widget for your agent to make…"
            foreground: Commons.Color.popups.text
            onAccepted: editor.create()
            Keys.onEscapePressed: editor.host.editing = false
          }

          Button {
            id: createButton
            text: "Create"
            bordered: true
            focusable: true
            enabled: ideaField.text.trim() !== ""
            foreground: Commons.Color.popups.text
            onClicked: editor.create()
          }
        }
      }
    }
  }
}
