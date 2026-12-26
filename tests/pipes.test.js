// Run: node --test tests/pipes.test.js
const { test } = require("node:test"), assert = require("node:assert"), { spawnSync } = require("node:child_process")
const qml = require("node:fs").readFileSync(__dirname + "/../widgets/pipes/Widget.qml", "utf8")

// The parser and the colors live in the widget, so take those functions out of it.
const source = name => new RegExp(`^( *)function ${name}\\([^]*?^\\1}`, "m").exec(qml)[0]
const load = (name, scope) => new Function("scope", `with (scope) { return ${source(name)} }`)(scope)

function parser() {
  const canvas = { row: 0, column: 0, cells: {}, requestPaint() {}, clear() { this.cells = {} }, themeColors: { reread() {} } }
  const feed = load("feed", canvas)
  return { canvas, read: output => output.split("\x1b[").forEach(feed) }
}

test("pipes.sh 1.3 and its git version", () => {
  const { canvas, read } = parser()
  read("\x1b[2;15H\x1b[1m\x1b[32m┃" + "\x1b[3;4H\x1b(B\x1b[m\x1b[1m\x1b[31m┏\x1b[?25l")
  assert.deepEqual(Object.values(canvas.cells), [{ x: 14, y: 1, color: 2, text: "┃" }, { x: 3, y: 2, color: 1, text: "┏" }])
  read("\x1bc\x1b]104\x07\x1b[!p")
  assert.deepEqual(canvas.cells, {})
})

test("the real pipes.sh, without a UTF-8 locale of its own", { skip: spawnSync("which", ["pipes.sh"]).status !== 0 }, () => {
  const environment = /environment: \((\{ TERM.*\})\)/.exec(qml)[1]
  // sleep holds stdin open, as the widget does: pipes.sh quits at the end of input.
  const run = spawnSync("bash", ["-c", 'sleep 2 | script -qefc "stty rows 11 cols 31; exec timeout --foreground 1 pipes.sh -f 20 -R" /dev/null'],
    { env: { ...process.env, LANG: "C", ...new Function(`return ${environment}`)() }, encoding: "utf8" })
  const { canvas, read } = parser()
  read(run.stdout.split("\x1bc")[0]) // quitting resets the terminal
  const cells = Object.values(canvas.cells)
  assert.ok(cells.length > 3, JSON.stringify(run.stdout.slice(0, 200)))
  assert.ok(cells.every(cell => "┃━┏┓┛┗".includes(cell.text)))
})

test("colors by name and by number", () => {
  const names = ["muted", "red", "green", "yellow", "blue", "magenta", "cyan", "foreground"]
  const color = (text, index) => load("ansiColor", { root: { colorNames: names }, themeColors: { text }, Commons: { Color: { foreground: "#fallback" } } })(index)
  assert.equal(color('color1 = "#000001"\nred = "#111111"', 1), "#111111")
  assert.equal(color("color8 = '#888888'", 0), "#888888")
  assert.equal(color('color7 = "#777777" # light', 7), "#777777")
  assert.equal(color("", 3), "#fallback")
})
