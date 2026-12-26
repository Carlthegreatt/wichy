import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "Layout.js" as Layout

ShellRoot {
  id: root

  readonly property string store: Quickshell.env("WICHY_STORE")
  readonly property real column: Style.space(300)
  readonly property real gap: Style.space(12)
  readonly property real margin: Style.space(24)

  property var stacks: []
  property var rules: ({ hiddenOn: [], hideIn: [], fixedHeights: {} }) // see Layout.parseRules
  property bool unreadable: false // layout.json is broken: leave it alone rather than overwrite it
  property var installed: [] // [{ id, folder, name, description, card, settings, missing }], see `wichy list`
  property var heights: ({}) // by widget id
  property bool editing: false
  property var editScreen: null
  property var layouts: ({}) // by workspace id, one of Layout.LAYOUTS
  readonly property string layoutDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/workspace-layouts"
  readonly property string workspaceIds: Hyprland.workspaces.values.map(workspace => workspace.id).filter(id => id > 0).join(" ")
  onWorkspaceIdsChanged: layoutReader.refresh()

  function info(id) { return installed.find(widget => widget.id === id) }

  function save(stacks, rules = root.rules) {
    if (unreadable) return
    root.stacks = stacks
    root.rules = rules
    layoutFile.setText(JSON.stringify(Object.assign({ stacks: stacks }, rules), null, 2) + "\n")
  }

  function setHeight(id, height) {
    if (heights[id] !== height) heights = Object.assign({}, heights, { [id]: height })
  }

  FileView {
    id: layoutFile
    path: root.store + "/layout.json"
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onFileChanged: reload()
    onLoadFailed: error => {
      // Only a missing file means a first run: anything else must not be overwritten.
      root.unreadable = error !== FileViewError.FileNotFound
      if (!root.unreadable) root.stacks = Layout.parse(JSON.stringify({ stacks: [{ edge: "right", x: root.margin, y: root.margin, widgets: ["flip-clock", "todo"] }] }))
    }
    onLoaded: {
      var stacks = Layout.parse(text())
      root.unreadable = stacks === null
      if (stacks) {
        root.stacks = stacks
        root.rules = Layout.parseRules(text())
      }
    }
  }

  Process {
    id: lister
    running: true
    command: [Quickshell.env("WICHY"), "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        // An unchanged list must not rebuild the widgets.
        var next = JSON.parse(text || "[]")
        if (JSON.stringify(next) === JSON.stringify(root.installed)) return
        root.installed = next
        var kept = {}
        for (var id in root.heights) if (root.info(id)) kept[id] = root.heights[id]
        root.heights = kept
      }
    }
  }

  Process {
    id: layoutReader
    property bool stale: false // something changed during a read

    function refresh() {
      if (running) stale = true
      if (running || root.workspaceIds === "") return
      // Set here: a binding would still hold the old ids when a new workspace asks for this.
      command = ["bash", "-c", "for id; do echo \"$id $(omarchy-hyprland-workspace-layout-current \"$id\")\"; done", "layouts"].concat(root.workspaceIds.split(" "))
      running = true
    }

    stdout: StdioCollector { onStreamFinished: root.layouts = Layout.parseLayouts(text) }
    onExited: {
      if (stale) Qt.callLater(refresh) // it still counts as running here
      stale = false
    }
  }

  // The layout of workspaces that have none of their own.
  FileView {
    path: root.layoutDir + "/default.lua"
    watchChanges: true
    printErrors: false
    onFileChanged: layoutReader.refresh()
  }

  // The shell gets a new theme handed to it; this process has to notice the switch.
  WatchedFile {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme.generation"
    onTextChanged: {
      Commons.Color.colorsFile.reload()
      Commons.Color.shellFile.reload()
      Style.scheduleRefresh()
    }
  }

  // Quickshell credits every workspace switch to the focused monitor and misses some, so ask Hyprland (as Omarchy's bar does).
  // Layers: the bar changes the room there is when it moves or hides.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!["workspacev2", "moveworkspacev2", "changeworkspaceid", "openlayer", "closelayer"].includes(event.name)) return
      Hyprland.refreshMonitors()
      Hyprland.refreshWorkspaces()
    }
  }

  // Unplugging the monitor the editor is on closes the editor, or the widgets would stay in edit mode without one.
  Connections {
    target: Quickshell
    function onScreensChanged() { if (!Quickshell.screens.includes(root.editScreen)) root.editing = false }
  }

  IpcHandler {
    target: "wichy"
    function edit(): void {
      // Picked here, so that the editor does not follow the pointer to another monitor.
      root.editScreen = Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
      root.editing = !root.editing
      if (root.editing) lister.running = true
    }
    function reload(): void { Quickshell.reload(true) }
  }

  Variants {
    model: Quickshell.screens

    Scope {
      id: monitor
      required property var modelData
      readonly property var hyprMonitor: Hyprland.monitorFor(modelData)
      readonly property var workspace: hyprMonitor?.activeWorkspace ?? null
      readonly property var reserved: hyprMonitor?.lastIpcObject?.reserved ?? [0, 0, 0, 0] // left, top, right, bottom: the bar
      readonly property var metrics: ({ width: modelData.width - reserved[0] - reserved[2], height: modelData.height - reserved[1] - reserved[3], column: root.column })
      readonly property bool shown: root.editing || Layout.shows(root.rules, workspace?.id ?? 0, workspace?.toplevels.values.length ?? 0, root.layouts[workspace?.id])

      // Written when the layout of the workspace in view changes.
      FileView {
        path: root.layoutDir + "/" + (monitor.workspace?.id ?? 0) + ".lua"
        watchChanges: true
        printErrors: false // absent while the workspace has the default layout
        onFileChanged: layoutReader.refresh()
      }

      // Keyed by content, so moving one stack leaves the others running. The width is left out, to resize without a restart.
      Variants {
        model: root.installed.length ? root.stacks.map(stack => JSON.stringify(Object.assign({}, stack, { width: 0 }))) : []

        PanelWindow {
          id: window
          required property string modelData
          readonly property var stack: JSON.parse(modelData)
          readonly property var spot: Layout.fit(Object.assign({}, stack, { width: implicitWidth }), implicitHeight, monitor.metrics)
          property int typing: 0 // widgets that want the keyboard
          property bool focusPrimed: false

          onTypingChanged: {
            focusPrimed = false
            if (typing) focusTimer.restart()
          }
          Timer { id: focusTimer; interval: 150; onTriggered: window.focusPrimed = true }

          screen: monitor.modelData
          visible: monitor.shown // hidden rather than unloaded, so half-typed text survives
          anchors { top: true; left: stack.edge === "left"; right: stack.edge === "right" }
          margins { top: spot.y; left: spot.x; right: spot.x }
          implicitWidth: root.stacks.find(other => other.widgets[0] === stack.widgets[0])?.width || root.column
          implicitHeight: Math.max(1, content.implicitHeight)
          exclusiveZone: 0
          color: "transparent"

          WlrLayershell.namespace: "wichy"
          WlrLayershell.layer: WlrLayer.Bottom
          // Exclusive takes the keyboard, OnDemand then lets a click elsewhere have it back.
          WlrLayershell.keyboardFocus: !typing ? WlrKeyboardFocus.None
            : (focusPrimed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive)

          Column {
            id: content
            width: parent.width
            spacing: root.gap

            Repeater {
              model: window.stack.widgets.filter(id => root.info(id))

              WidgetSlot {
                required property string modelData
                width: content.width
                height: implicitHeight
                info: root.info(modelData) ?? {}
                fixedHeight: root.rules.fixedHeights[modelData] ?? 0
                onHeightChanged: root.setHeight(modelData, height)
                onWantsKeyboardChanged: window.typing += wantsKeyboard ? 1 : -1
                Component.onDestruction: if (wantsKeyboard) window.typing -= 1
              }
            }
          }

          TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: Quickshell.execDetached([Quickshell.env("WICHY"), "edit"])
          }
        }
      }
    }
  }

  LazyLoader {
    active: root.editing
    Editor {
      host: root
      screen: root.editScreen
    }
  }
}
