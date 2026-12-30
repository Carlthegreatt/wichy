# Wichy

Widgets for your [Omarchy](https://omarchy.org) wallpaper: a clock, a todo list,
a Spotify player and more. They sit on the wallpaper behind your windows, and
you arrange them with the mouse. They follow your theme.

![A Spotify player, two clocks, pipes and a todo list on a wallpaper](preview.png)

## Quick start

1. Install it. A flip clock and a todo list appear on the right of your
   wallpaper.

   ```sh
   omarchy plugin add https://github.com/Carlthegreatt/wichy --enable
   ```

2. Go to an empty workspace and **right-click a widget**. The editor opens.
3. Drag the widgets where you want them, and click a name such as **+ Spotify**
   to add one.
4. Press Esc. Everything is saved as you go.

No widget to right-click? Press Super+Space, type **widgets** and
press Enter. This command opens the editor too:

```sh
omarchy-shell io.github.carlthegreatt.wichy edit
```

## The editor

![The editor: frames around three widgets, and a panel to add widgets and choose where they show](editor.png)

On each widget:

|   | Do this           | What happens                                                     |
| - | ----------------- | ---------------------------------------------------------------- |
| 1 | Drag the widget   | Moves it. It snaps into line with the other widgets or right beside one, and a line shows where. |
| 2 | Drag the corner   | Resizes it. It snaps to the size of the widgets beside it.       |
| 3 | Click the gear    | Opens the widget's settings, if it has any.                      |
| 4 | Click the arrow   | Puts back the default size. Only there after you resized.        |
| 5 | Click ×           | Takes the widget off the wallpaper. Its settings and data stay.  |

In the panel, for all widgets together:

|   | Row                            | What it does                                        |
| - | ------------------------------ | --------------------------------------------------- |
| 6 | **+ Name**                     | Adds that widget.                                   |
| 7 | **Show on workspaces**         | Click a number to hide or show the widgets there.   |
| 8 | **Hide when a window is open** | Hides the widgets on a workspace that has a window: always, or only when its layout is floating, tiled or scrolling. |
| 9 | **Create**                     | Has your AI agent make a new widget ([more](#make-your-own-widget)). |

**Make a column** by dropping one widget on another. Widgets in a column share
one width, and the lower ones move when one above them grows. Drag a widget out
to separate it.

**Close the editor** with Esc, Done, or a click on an empty spot.

## Widgets

| Widget         | What you can do with it                                                      | Settings                                  | Needs |
| -------------- | ---------------------------------------------------------------------------- | ----------------------------------------- | ----- |
| **Flip clock** | See the time on split-flap cards                                             | 24-hour time, seconds, AM/PM              |       |
| **Todo**       | Click + and type to add tasks, Enter after each. Click a task to check it off | Show completed, clear completed           |       |
| **Spotify**    | Play, pause, skip and seek. Click the cover to show, hide or open Spotify    | Five looks: glass, classic, cover, vinyl, cassette | Spotify's app, or its web app in Chromium, Chrome, Brave or Edge |
| **Pomodoro**   | Switch between a clock and a focus timer. Point at it for the buttons, and full screen | Minutes, rounds, start the next by itself, sounds |       |
| **Batteries**  | See the charge of the laptop and your paired devices                         | Show percentage, which devices show       |       |
| **Pictures**   | See your own pictures, a new one every ten minutes or with a click           | Choose pictures                           |       |
| **Year dots**  | See a dot for each day of the year, with today lit up                        |                                           |       |
| **Cava**       | Watch bars move with the sound                                               |                                           | `omarchy pkg add cava` |
| **Pipes**      | Watch pipes.sh draw                                                          |                                           | `omarchy pkg aur add pipes.sh` |
| **TTY clock**  | See the time in blocks, 24-hour only                                         |                                           | `omarchy pkg aur add tty-clock` |

If a widget's program is missing, the widget shows the command that installs it.

## Open the editor with a key

Add this to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + W", "Edit widgets", "omarchy-shell io.github.carlthegreatt.wichy edit")
```

## Make your own widget

**With your agent:** describe the widget in the editor, for example "days until
my next holiday", and press Create. Omarchy's default agent opens and builds it.
When it is done, open the editor again and click the new widget's name to add
it.

**By hand:** a widget is a folder with two files in `~/.config/omarchy/wichy/`.
[AUTHORING.md](AUTHORING.md) has a working example and the rules.

**From one of these:** copy its folder from
`~/.config/omarchy/plugins/io.github.carlthegreatt.wichy/widgets/` to
`~/.config/omarchy/wichy/` and change the copy. Yours is used instead, and
updates leave it alone.

A widget is code that can do anything you can on your computer. Read it before
you add it, whoever made it.

## If something looks wrong

- **No widgets.** Try an empty workspace, then open the editor from the menu
  and check rows 7 and 8. While the editor is open, every widget shows.
- **"layout.json is broken".** Fix `~/.config/omarchy/wichy/layout.json`, or
  delete it to start again with the clock and the todo list.
- **"Can't read …" in the todo list.** The task file is damaged. Wichy leaves it
  as it is, so you can repair it.

## Good to know

- Every monitor shows the same widgets in the same places. On a second monitor,
  workspaces 11–20 count as 1–10.
- Each widget can be placed once.
- Widgets run apart from Omarchy's shell, so a broken one can't freeze your bar
  or lock screen. They pause while hidden.
- Nothing goes online, except that the Spotify widget downloads album covers
  from the address the Spotify app gives.

## Files

| Where                                   | What                                      |
| --------------------------------------- | ----------------------------------------- |
| `~/.config/omarchy/wichy/layout.json`   | Where the widgets are and when they show  |
| `~/.config/omarchy/wichy/<widget>/`     | A widget's settings, and your own widgets |
| `~/.local/state/wichy/`                 | Your tasks, the pomodoro timer, and the last song played |
| `~/.config/omarchy/extensions/omarchy-menu.jsonc` | Your Omarchy menu, where Wichy adds one line for **Widgets** the first time it starts. It backs the file up first |

To keep tasks in another file, put `{ "file": "~/path/to/tasks.json" }` in
`~/.config/omarchy/wichy/todo/settings.json`.

## Update or remove

```sh
omarchy plugin update io.github.carlthegreatt.wichy
omarchy plugin remove io.github.carlthegreatt.wichy
```

Removing Wichy hides its menu entry and keeps your layout, widgets and tasks.

## Development

```sh
node --test tests/*.test.js
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests/tst_flip.qml
```

## License

[MIT](LICENSE)
