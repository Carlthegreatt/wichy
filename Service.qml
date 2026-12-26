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

  // The app entry that `wichy run` made goes when the plugin is turned off or removed, but not when it only reloads.
  Component.onDestruction: Quickshell.execDetached(["bash", "-c",
    'sleep 5; jq -e \'any(.plugins[]?; .id == "io.github.carlthegreatt.wichy") | not\' ~/.config/omarchy/shell.json >/dev/null && '
    + 'rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/applications/io.github.carlthegreatt.wichy.desktop" "${XDG_STATE_HOME:-$HOME/.local/state}/wichy/app-entry-made"'])

  Timer { id: restart; interval: 3000; onTriggered: host.running = true }

  // For keys and menus: omarchy-shell io.github.carlthegreatt.wichy edit
  IpcHandler {
    target: "io.github.carlthegreatt.wichy"
    function edit(): void { Quickshell.execDetached([root.wichy, "edit"]) }
  }
}
