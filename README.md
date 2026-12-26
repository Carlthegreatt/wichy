# Wichy

![Wichy: a flip clock, a todo list and other widgets on an Omarchy wallpaper](preview.png)

Widgets on your [Omarchy](https://omarchy.org) wallpaper. Drag them where you
want them, stack them in columns, and describe a new one to have your default
agent make it. Everything follows your theme.

- **Place them freely.** Widgets snap to the edges and centers of the others,
  however far apart, with a line that shows what they are lined up with.
- **Stack them.** Drop one on another to make a column. Widgets in a column
  share a width and move down as those above them grow.
- **Resize them.** Drag the corner square: the width is the column's, the
  height the widget's own. The undo arrow puts the size back.
- **Choose where they show.** Turn workspaces 1–10 on or off, and hide the
  widgets while a window is open: always, or only on floating, tiled or
  scrolling workspaces.
- **Make your own.** Type what you want in the editor and press Create. Your
  default agent opens with the request and [the guide](AUTHORING.md). Nothing
  is placed until you add it.
- **Out of the way.** Widgets run in a process of their own, so a broken one
  can't freeze your bar or lock screen, and they pause while hidden.

## Widgets

| Widget     | What it does                                            | Needs       |
| ---------- | ------------------------------------------------------- | ----------- |
| Flip clock | A split-flap clock                                      |             |
| Todo       | Add, check off and clear tasks                          |             |
| Spotify    | What Spotify plays, with controls, in five looks        | the app, or the web app in a Chromium-family browser |
| Cava       | Bars that move with the sound                           | `cava`      |
| Pipes      | pipes.sh in your theme's colors                         | `pipes.sh`  |
| TTY clock  | tty-clock (24-hour) in your theme's accent color        | `tty-clock` |

You start with the flip clock and the todo list. A widget whose program is
missing shows the command that installs it; `pipes.sh` and `tty-clock` come from
the AUR.

Nothing goes online, with one exception: the Spotify widget downloads the album
cover from the address the native Spotify app gives for it.

## Install

```sh
omarchy plugin add https://github.com/Carlthegreatt/wichy --enable
```

## Use

**Right-click any widget** to open the editor. Or run this, which also works
when no widget is showing:

```sh
omarchy-shell io.github.carlthegreatt.wichy edit
```

In the editor, drag to move, use the corner square to resize, the gear for a
widget's settings, and × to take it off. Esc, Done or a click on an empty spot
closes it.

**A key**, in `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + W", "Edit widgets", "omarchy-shell io.github.carlthegreatt.wichy edit")
```

**The Omarchy menu**, in `~/.config/omarchy/extensions/omarchy-menu.jsonc`:

```jsonc
"appearance.wichy": {"icon":"󰕮","label":"Widgets","action":"omarchy-shell io.github.carlthegreatt.wichy edit"},
```

## Make a widget

A widget is a folder with a `Widget.qml` and a `widget.json` in
`~/.config/omarchy/wichy/`. [AUTHORING.md](AUTHORING.md) has the rules and a
small example. To change one that comes with Wichy, copy its folder there from
`widgets/`; yours is used in its place, and updates leave it alone.

Widgets are code with the same access to your files as you. Read one before
you add it, whether an agent or another person made it.

The todo list can use a task file elsewhere: add
`"file": "~/path/to/tasks.json"` to `~/.config/omarchy/wichy/todo/settings.json`.

## Files

```
~/.config/omarchy/wichy/
├── layout.json          where widgets are, and when they show
├── <id>/settings.json   a widget's settings
└── <id>/Widget.qml      your own widgets
~/.local/state/wichy/    your tasks, and the last song played
```

## Update and remove

```sh
omarchy plugin update io.github.carlthegreatt.wichy
omarchy plugin remove io.github.carlthegreatt.wichy
```

Removing it leaves your layout, widgets and tasks in the folders above.

## Limits

- Every monitor shows the same layout, and each widget can be placed once.
- Widgets are lined up when you drop them, not tied together.

## Development

```sh
node --test tests/*.test.js
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests/tst_flip.qml
```

## License

MIT
