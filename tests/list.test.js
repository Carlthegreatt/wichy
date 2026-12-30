// `wichy list`: bundled and own widgets, and what they need.
const test = require("node:test"), assert = require("node:assert"), fs = require("node:fs"), os = require("node:os"), path = require("node:path")
const { execFileSync } = require("node:child_process")

function list(widgets) {
  const store = fs.mkdtempSync(path.join(os.tmpdir(), "wichy-"))
  try {
    for (const [id, info] of Object.entries(widgets)) {
      fs.mkdirSync(path.join(store, id))
      fs.writeFileSync(path.join(store, id, "Widget.qml"), "")
      if (info !== null) fs.writeFileSync(path.join(store, id, "widget.json"), info)
    }
    fs.mkdirSync(path.join(store, "flip-clock")) // only a bundled widget's settings
    const out = execFileSync(path.join(__dirname, "../wichy"), ["list"], { env: { ...process.env, WICHY_STORE: store, XDG_RUNTIME_DIR: store } })
    return { store, found: Object.fromEntries(JSON.parse(out).map(w => [w.id, w])) }
  } finally {
    fs.rmSync(store, { recursive: true })
  }
}

test("bundled widgets are there, and the user's own replaces one with the same id", () => {
  const { store, found } = list({ todo: '{"name":"Mine","card":false}' })
  assert.deepEqual(Object.keys(found).sort(), ["batteries", "cava", "flip-clock", "pictures", "pipes", "pomodoro", "spotify", "todo", "tty-clock", "year-dots"])
  assert.deepEqual([found.todo.name, found.todo.card, found.todo.folder], ["Mine", false, path.join(store, "todo")])
  assert.match(found["flip-clock"].folder, /widgets\/flip-clock$/)
})
test("a broken widget.json or an odd folder name does no harm", () => {
  const { found } = list({ broken: "{", list: "[1]", bare: null, "Has Space": "{}", odd: '{"name":["x"],"needs":["a"],"card":0}', "--help": "{}" })
  assert.deepEqual([found.broken.name, found.list.name, found.bare.name, found.bare.card], ["broken", "list", "bare", true])
  assert.deepEqual([found.odd.name, found.odd.missing], ['["x"]', []])
  assert.equal(found["Has Space"], undefined)
  assert.equal(found["--help"], undefined)
})
test("lists the programs that are missing, with how to install them", () => {
  const { found } = list({ a: '{"needs":{"bash":"x","no-such program":"omarchy pkg add y"}}' })
  assert.deepEqual(found.a.missing, [{ program: "no-such program", install: "omarchy pkg add y" }])
})
