# Making a Wichy widget

A widget is a folder in `~/.config/omarchy/wichy/<id>/` (`<id>`: lowercase letters, digits, dashes) with two files.

`widget.json`

```json
{ "name": "Uptime", "description": "How long this machine has been up", "card": true }
```

`card: false` leaves out the theme's see-through card and its padding, for a widget that draws its own background.

`Widget.qml`

```qml
import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

Text {
  id: root
  property string uptime: "…"

  text: uptime
  textFormat: Text.PlainText
  wrapMode: Text.Wrap
  color: Commons.Color.popups.text
  font.family: Style.font.family
  font.pixelSize: Style.font.body

  Process {
    id: reader
    running: true
    command: ["uptime", "-p"]
    stdout: StdioCollector { onStreamFinished: root.uptime = text.trim() }
  }
  Timer { interval: 60000; running: true; repeat: true; onTriggered: reader.running = true }
}
```

## Rules

- The host sets the root item's `width` (usually about 250, but the user can resize it from 140 up, so adapt to it). The root must have an `implicitHeight`; widgets below move when it changes. Keep it under 400 and scroll longer content.
- If the widget can fill any height, also give the root `property real fixedHeight: 0`. The host sets it once the user drags a height; use it when above 0, as in `implicitHeight: fixedHeight || Style.space(176)`.
- Use the theme: `Commons.Color.popups.text`, `Commons.Color.popups.background`, `Commons.Color.accent`, `Commons.Color.urgent`, `Style.font.*`, `Style.space(px)`, `Style.cornerRadius`. Write `Commons.Color`, since plain `Color` can be hidden by another import. Ready-made controls (`Button`, `TextField`, `ToggleSwitch`, `PanelActionButton`) are in `qs.Ui`, whose source is in `/usr/share/omarchy/shell/Ui/`.
- To take typing, set `property bool wantsKeyboard` on the root to true while a field is open, and back to false after.
- Right-click belongs to the host (it opens the editor).
- If the widget has settings, put their controls in `Settings.qml` beside `Widget.qml`, not in the widget. The editor shows a gear for it and sets its `width`; the root needs an `implicitHeight`. It writes `Quickshell.env("WICHY_STORE") + "/<id>/settings.json"`, which `Widget.qml` reads with `watchChanges: true` (`spotify` and `todo` show how).
- Keep files the widget needs in its own folder, and never write there. Other data goes in `~/.local/state/wichy/`.
- A program that Omarchy does not come with goes in `widget.json`, with the command that installs it: `"needs": { "cava": "omarchy pkg add cava" }`. Without the program, that command is shown in place of the widget.
- It runs all day on a laptop: update no more often than needed, and animate only when asked to.
- The user can hide widgets on some workspaces. Stop frequent timers, animations and long-running commands unless `QsWindow.window?.visible` is true: it is undefined while hidden (needs `import Quickshell`; `pipes` shows how).
- Commands are argument lists, never a shell string built from data. Text from files, the network or commands gets `textFormat: Text.PlainText`. Use HTTPS with a time limit, and tell the user what a widget contacts.
- Never read passwords, tokens or keys unless the user asked for exactly that.
- Working examples are in the `widgets` folder beside this file. Never edit those, an update replaces them: to change one, copy its folder to `~/.config/omarchy/wichy/`, where a widget with the same id wins.

## Check it

```bash
~/.config/omarchy/plugins/io.github.carlthegreatt.wichy/wichy preview ~/.config/omarchy/wichy/<id> /tmp/<id>.png
```

It prints QML errors and saves a screenshot: look at it and fix what is wrong. After changing a widget that is already placed, run `wichy reload` with the same script.

Do not edit `layout.json`. When it works, tell the user to add it: right-click any widget, or run `omarchy-shell io.github.carlthegreatt.wichy edit`, and click its name.
