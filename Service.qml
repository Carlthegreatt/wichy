import QtQuick
import Quickshell
import Quickshell.Io

// Widgets run in their own process, so a broken one cannot freeze the bar, notifications or the lock screen.
Item {
  id: root

  readonly property string wichy: decodeURIComponent(Qt.resolvedUrl("wichy").toString().replace("file://", ""))

  Process {
    id: host
    running: true
    command: [root.wichy, "run"]
    onExited: restart.start()
  }

  Timer { id: restart; interval: 3000; onTriggered: host.running = true }

  // For keys and menus: omarchy-shell io.github.carlthegreatt.wichy edit
  IpcHandler {
    target: "io.github.carlthegreatt.wichy"
    function edit(): void { Quickshell.execDetached([root.wichy, "edit"]) }
  }
}
