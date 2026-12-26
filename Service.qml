import QtQuick
import Quickshell.Io

// Widgets run in their own process, so a broken one cannot freeze the bar, notifications or the lock screen.
Item {
  Process {
    id: host
    running: true
    command: [Qt.resolvedUrl("widgets").toString().replace("file://", ""), "run"]
    onExited: restart.start()
  }

  Timer { id: restart; interval: 3000; onTriggered: host.running = true }
}
