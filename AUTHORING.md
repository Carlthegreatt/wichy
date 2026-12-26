# Making a Wichy widget

A widget sits on the wallpaper all day and is read in a second, from the corner
of an eye. A good one shows one thing, is right at any size and in any theme, and
costs nothing while nobody looks at it.

## Before you write

- **Pick the one thing it tells or does.** "The next bus" is a widget; a
  timetable is an app. Everything that does not serve it goes.
- **Find where the data comes from, and run that first.** Look at the real
  output, also when it is empty or fails, before you draw anything.
- **Look at the closest widget** in the `widgets` folder beside this file:

  | Your widget                               | Start from   |
  | ----------------------------------------- | ------------ |
  | A number, a status, a command's output    | the example below |
  | Lists, typing, saving what the user enters | `todo`      |
  | Time                                      | `flip-clock` |
  | Media, pictures, several looks            | `spotify`    |
  | A program that keeps running              | `cava`       |
  | A terminal program's picture              | `pipes`, `tty-clock` |

- Ask the user only what you can't find out or choose yourself, such as which
  city. Add no options they did not ask for.

## The files

A widget is a folder, `~/.config/omarchy/wichy/<id>/`. The id has lowercase
letters, digits and dashes.

| File           |          |                                                            |
| -------------- | -------- | ---------------------------------------------------------- |
| `widget.json`  | needed   | Its name and description, for the editor                   |
| `Widget.qml`   | needed   | The widget                                                 |
| `Settings.qml` | optional | Its settings. The editor shows a gear when this file exists |

This is a complete widget, `disk`.

`widget.json`

```json
{ "name": "Disk", "description": "How full the disk is" }
```

`Widget.qml`

```qml
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// How full the disk is.
Column {
  id: root

  property real used: -1 // 0 to 1, below 0 until it is known
  property string free: ""
  property bool failed: false
  readonly property bool shown: QsWindow.window?.visible ?? false // there is no window while hidden

  spacing: Style.space(8)

  Item {
    width: parent.width
    height: value.implicitHeight

    Text {
      anchors { left: parent.left; right: value.left; baseline: value.baseline }
      text: "Disk"
      elide: Text.ElideRight
      color: Util.alpha(Commons.Color.popups.text, 0.7)
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
    Text {
      id: value
      anchors.right: parent.right
      text: root.failed ? "Can't read it" : root.used < 0 ? "…" : settings.showFree ? root.free + " free" : Math.round(root.used * 100) + "%"
      textFormat: Text.PlainText
      color: root.failed ? Commons.Color.urgent : Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.title
    }
  }

  Rectangle {
    width: parent.width
    height: Style.space(6)
    radius: height / 2
    color: Util.alpha(Commons.Color.popups.text, 0.15)

    Rectangle {
      width: parent.width * Math.max(0, root.used)
      height: parent.height
      radius: parent.radius
      color: root.used > 0.9 ? Commons.Color.urgent : Commons.Color.accent
    }
  }

  Process {
    id: reader
    command: ["df", "-B1", "--output=used,avail", "/"]
    stdout: StdioCollector {
      onStreamFinished: {
        var [used, avail] = text.trim().split("\n").pop().trim().split(/\s+/).map(Number)
        root.failed = !(used + avail > 0) // also when the command failed
        if (root.failed) return
        root.used = used / (used + avail)
        root.free = Math.round(avail / 1e9) + " GB"
      }
    }
  }
  Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: root.shown; onTriggered: reader.running = true }

  FileView {
    path: Quickshell.env("WICHY_STORE") + "/disk/settings.json"
    watchChanges: true
    printErrors: false // absent until the first change
    onFileChanged: reload()

    JsonAdapter { id: settings; property bool showFree: false }
  }
}
```

`Settings.qml`

```qml
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  implicitHeight: toggle.implicitHeight

  FileView {
    id: file
    path: Quickshell.env("WICHY_STORE") + "/disk/settings.json"
    blockLoading: true
    atomicWrites: true
    printErrors: false // absent until the first change

    JsonAdapter { id: settings; property bool showFree: false } // the same defaults as in Widget.qml
  }

  Text {
    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
    text: "Show free space"
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  ToggleSwitch {
    id: toggle
    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
    checked: settings.showFree
    foreground: Commons.Color.popups.text
    Accessible.role: Accessible.CheckBox
    Accessible.name: "Show free space"
    Accessible.checked: checked
    onToggled: {
      settings.showFree = !checked
      file.writeAdapter()
    }
  }
}
```

## Make it look right

- **One thing stands out.** The value is large or bright; its label is smaller
  and `Util.alpha(Commons.Color.popups.text, 0.7)`. Two text sizes are enough.
  Leave out a label when the value explains itself.
- **Only theme colors**, or it breaks on the next theme and on light ones.
  Text is `Commons.Color.popups.text`. `Commons.Color.accent` is for the one
  highlight, and as a fill, such as a bar: in many themes it is too dim for
  text. `Commons.Color.urgent` is for what needs attention. Write `Commons.Color`: plain `Color` can be hidden by another
  import.
- **Only `Style` sizes**: `Style.space(px)` for distances, `Style.cornerRadius`,
  `Style.font.family`, and `Style.font.caption`, `bodySmall`, `body`, `title`,
  `heading`, `display` for text. They follow the user's text size.
- **Let the card be the frame.** Wichy puts the widget on the theme's
  see-through card, with padding. Add no background, border or outer margin.
  For a widget that is its own shape, such as an album cover, set
  `"card": false` in `widget.json` and draw to the edges.
- **Nothing jumps.** Keep the height the same between "loading" and the value
  (`height: Math.max(metrics.height, implicitHeight)`, with a `FontMetrics` for
  the value's font), and let a changing number grow away from its fixed side.
- **Still by default.** Animate only to show a change, under 300 ms, with
  `Style.duration(ms)` so that it is off for users who turned animations off.
- **Controls** are in `qs.Ui`: `Button`, `PanelActionButton` (an icon),
  `ToggleSwitch`, `TextField`, `NumberField`, `Dropdown`. Their source is in
  `/usr/share/omarchy/shell/Ui/`. Icons are Nerd Font characters. Give each
  control `foreground: Commons.Color.popups.text`, an `Accessible.role` and
  `Accessible.name`, and an `Accessible.onPressAction` that does what a click
  does.

## Make it fit

- The host sets the root's `width`. It is usually about 276, but the user can
  drag it from 136 up to the whole screen. Use `width: parent.width` and anchors, not
  fixed widths. Give text `elide` or `wrapMode`.
- The root needs an `implicitHeight` (a `Column` or `Text` has one). Widgets
  below it move when it changes. Stay under 400 and scroll what is longer.
- If the widget can fill any height, such as a list or a graph, give the root
  `property real fixedHeight: 0`. The host sets it when the user drags a height:
  `implicitHeight: fixedHeight || Style.space(176)`.

## Say what is going on

The user can't see a log. Handle each of these, in a few plain words, in the
place where the value goes:

| State                | Show                                                       |
| -------------------- | ---------------------------------------------------------- |
| Not known yet        | `…`, or the last value                                     |
| Nothing there        | Say so: "All clear", "No events today"                     |
| Failed               | What failed, in `Commons.Color.urgent`: "Can't reach the weather service". Keep trying at the normal pace |
| Old, after a failure | The last value with its age, never as if it were new       |
| Not set up           | What to do: "Pick a city: right-click, then the gear"      |

A program that Omarchy does not come with goes in `widget.json`, with the command
that installs it. Without the program, Wichy shows that command in place of the
widget:

```json
"needs": { "cava": "omarchy pkg add cava" }
```

## Cost nothing when hidden

The user can hide widgets on some workspaces or behind windows.

- Tie timers, animations and commands to `shown`, as in the example.
  `triggeredOnStart` makes the value fresh when the widget comes back.
- Update as rarely as is still useful: the disk each minute, the weather each
  half hour. For the time, use a `Timer` as `flip-clock` does, not `SystemClock`.
  What starts over each day needs the date saved with it, and a look at the date
  now and then. Prefer being told over asking:
  `watchChanges` on a file, or Quickshell's own services for media, battery,
  sound and Bluetooth.
- A program that keeps running must stop with the widget, also after a crash:
  start it with `["setpriv", "--pdeathsig", "KILL", "program", …]`. Pause or stop
  it while hidden, and start it again no more than once a second (`cava`).

## Handle data safely

- **Commands are lists**, `["df", "/"]`, never a shell line with data pasted in.
  If you need a shell, pass the data as arguments:
  `["bash", "-c", 'grep -c -- "$1" "$2"', "bash", word, path]`.
- **Text from anywhere else** (files, commands, the network, song titles) gets
  `textFormat: Text.PlainText`, or it can be read as markup and load pictures.
- **The network**: HTTPS, a time limit and a size limit, such as
  `curl -sf --proto =https --max-time 10 --max-filesize 1000000 <address>`. Check
  that the answer is what you expect before you use it. Tell the user what the
  widget contacts and what it sends.
- **Never read passwords, tokens or keys** unless the user asked for exactly that.

| What                     | Where                                                         |
| ------------------------ | ------------------------------------------------------------- |
| Settings                 | `$WICHY_STORE/<id>/settings.json`, written by `Settings.qml`  |
| What the user enters     | `~/.local/state/wichy/<id>.json` (`$XDG_STATE_HOME` if set)   |
| What can be fetched again | `~/.cache/wichy/<id>/` (`$XDG_CACHE_HOME` if set)            |

If the user enters something, never lose it. This keeps a count, and works the
same for anything that fits in JSON:

```qml
  property int count: 0
  property string problem: "" // show it in place of the value

  // What is on disk, or null when it must not be written over.
  function read() {
    file.error = -1
    file.reload()
    var text = file.text().trim() // before looking at the error, which is only set by this
    var saved = null
    if (file.error === FileViewError.FileNotFound || (file.error === -1 && !text)) saved = { count: 0 }
    else if (file.error === -1) {
      try { saved = JSON.parse(text) } catch (error) {}
      if (!Number.isInteger(saved?.count)) saved = null
    }
    problem = saved ? "" : "Can't read " + file.path
    if (saved) count = saved.count
    return saved
  }

  // Starts from the file, since every monitor runs its own copy of the widget.
  function add(amount) {
    var saved = read()
    if (!saved) return
    saved.count += amount
    file.saved = true
    file.setText(JSON.stringify(saved) + "\n")
    file.waitForJob()
    if (file.saved) count = saved.count
    else problem = "Can't save " + file.path
  }

  Component.onCompleted: read()

  FileView {
    id: file
    property int error: -1
    property bool saved: true
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/wichy/water.json"
    preload: false
    blockAllReads: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    onLoadFailed: code => error = code
    onSaveFailed: saved = false
  }

  // Follows changes made elsewhere. A file in a missing folder is not watched, so make that first.
  FileView {
    id: watcher
    path: file.path
    preload: false
    watchChanges: true
    printErrors: false
    onFileChanged: { reload(); read() }
  }
  Process {
    running: true
    command: ["mkdir", "-p", file.path.slice(0, file.path.lastIndexOf("/"))]
    onExited: watcher.reload()
  }
```

If the user types it, clear the field only once it is saved.

## Work with the host

- **Right-click** belongs to Wichy: it opens the editor.
- **Typing**: set `property bool wantsKeyboard` on the root to true while a field
  is open, and to false after. Close the field on Esc.
- **Settings** go in `Settings.qml`, never in the widget. The editor sets its
  `width`; its root needs an `implicitHeight` too.
- **Pictures, scripts and other QML files** go in the widget's folder:
  `Qt.resolvedUrl("cover.png")`. `settings.json` is the only file that is written
  there.
- **Never edit the `widgets` folder** beside this file, as updates replace it. To
  change one of those, copy its folder to `~/.config/omarchy/wichy/`: a widget
  there wins over one with the same id.

## QML traps

- A `FileView` that can't read its file gives an empty text, and `onLoadFailed`
  comes only once `text()` is called. Take the text first, then look at the
  error, or a locked file passes for an empty one and gets written over.
- `QsWindow.window` is null while the widget is hidden: write
  `QsWindow.window?.visible ?? false`.
- These don't exist here: `matchAll`, `Array.flat`, `Object.fromEntries`.
- `anchors` don't work on the axis that a `Column` or `Row` lays out.
- A `Repeater` whose `model` is a new array makes all its rows anew. That closes
  an open field and cuts a click short: hide rows with `visible` instead of
  leaving them out.
- Assigning to a property ends its binding. Change what it is bound to.
- Don't name a property after one that every item has: `state`, `data`,
  `visible`, `enabled`.

## Check it

`wichy` is in the plugin's folder:

```sh
wichy=~/.config/omarchy/plugins/io.github.carlthegreatt.wichy/wichy
$wichy preview ~/.config/omarchy/wichy/<id> /tmp/<id>.png
$wichy preview ~/.config/omarchy/wichy/<id> /tmp/<id>-narrow.png 160
$wichy preview ~/.config/omarchy/wichy/<id> /tmp/<id>-wide.png 600
```

Each prints the QML errors and saves a picture. The last number is the width with
the card; 160 is the narrowest. The widget runs for real, in a corner of the
screen, for a few seconds. **Look at the pictures** and fix what is wrong. To see the settings, copy the folder to a temporary one, put `Settings.qml`
in place of its `Widget.qml`, and preview that.

A preview uses the user's real settings and data. To try the widget with other
data, or a broken file, give it folders of its own:

```sh
WICHY_STORE=/tmp/try/store XDG_STATE_HOME=/tmp/try/state $wichy preview …
```

Pictures don't press buttons. Test what a button does in a temporary copy: a
`Timer` that calls the function, and `console.warn` with the result. The preview
prints warnings, not `console.log`.

Then go through this list:

- [ ] No errors, and nothing cut off or overlapping at 160 and 600 wide.
- [ ] The one thing it shows is clear at a glance.
- [ ] Long text, no data, and a failing command, broken file or no network each
      look right. Try them, in a temporary copy.
- [ ] No color or font size is written as a number.
- [ ] Nothing runs while it is hidden.
- [ ] What the user enters survives a restart and a broken file.

After changing a widget that is already placed, run `$wichy reload`.

Don't edit `layout.json`. When the widget works, tell the user what it shows, what
it contacts, and how to add it: right-click any widget, or search "widgets" in the
Omarchy menu, and click its name.
