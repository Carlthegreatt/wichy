// The screen tty-clock draws on, for the few escape codes TERM=ansi.sys has. No QML in here, so node can test it.

var COLUMNS = 35, ROWS = 7 // tty-clock's own size, without the date

function create() {
  return { x: 0, y: 0, painted: false, cells: Array(ROWS * COLUMNS).fill(" ") }
}

// One escape sequence, without its leading "ESC [", and any text after it. Returns whether the picture changed.
// shortcut: only the codes of ansi.sys, add the others to use another TERM.
function feed(screen, sequence) {
  var parts = /^([\d;]*)([A-Za-z])([^]*)$/.exec(sequence)
  if (!parts) return false
  var before = screen.cells.join("")
  var numbers = parts[1].split(";").map(Number)
  switch (parts[2]) {
  case "H": screen.y = (numbers[0] || 1) - 1; screen.x = (numbers[1] || 1) - 1; break
  case "A": screen.y -= numbers[0] || 1; break
  case "B": screen.y += numbers[0] || 1; break
  case "C": screen.x += numbers[0] || 1; break
  case "J": screen.cells.fill(" "); screen.x = screen.y = 0; break // ansi.sys also moves to the corner
  case "K": screen.cells.fill(" ", screen.y * COLUMNS + screen.x, (screen.y + 1) * COLUMNS); break
  case "m": for (var n of numbers) if (n === 0 || (n >= 40 && n <= 47)) screen.painted = n > 40; break
  }
  for (var c of parts[3]) {
    if (c === "\b") screen.x--
    else if (c === "\r") screen.x = 0
    else if (c === "\n") screen.y++
    else if (c >= " ") {
      if (screen.x < COLUMNS && screen.y < ROWS) screen.cells[screen.y * COLUMNS + screen.x] = screen.painted ? "█" : c
      screen.x++
    }
  }
  return screen.cells.join("") !== before
}

// What to draw: each stretch of blocks, with its place in cells.
function runs(screen) {
  var found = [], stretch = /█+/g, match
  for (var y = 0; y < ROWS; y++) {
    var line = screen.cells.slice(y * COLUMNS, (y + 1) * COLUMNS).join("")
    while ((match = stretch.exec(line))) // Qt has no matchAll
      found.push({ x: match.index, y: y, length: match[0].length })
  }
  return found
}

if (typeof module !== "undefined") module.exports = { COLUMNS, ROWS, create, feed, runs }
