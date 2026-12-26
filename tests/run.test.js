// `wichy run`: the menu entry, with a stand-in for the host.
const test = require("node:test"), assert = require("node:assert"), fs = require("node:fs"), os = require("node:os"), path = require("node:path")
const { execFileSync } = require("node:child_process")

// As Omarchy's MenuModel.js reads it.
const parse = raw => JSON.parse(raw.replace(/^\s*\/\/[^\n]*(\n|$)/gm, "").replace(/,(\s*[}\]])/g, "$1"))

function start(before, between = () => {}) {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "wichy-")), folder = path.join(home, ".config/omarchy/extensions"), menu = path.join(folder, "omarchy-menu.jsonc")
  try {
    fs.writeFileSync(path.join(home, "setpriv"), "#!/bin/sh\n", { mode: 0o755 })
    if (before !== null) {
      fs.mkdirSync(folder, { recursive: true })
      fs.writeFileSync(menu, before)
    }
    const run = () => execFileSync(path.join(__dirname, "../wichy"), ["run"],
      { env: { PATH: home + ":" + process.env.PATH, HOME: home, XDG_RUNTIME_DIR: home } })
    run()
    between(menu)
    run()
    const backups = fs.existsSync(folder) ? fs.readdirSync(folder).filter(name => name.includes(".bak.")) : []
    return { after: fs.readFileSync(menu, "utf8"), backups: backups.map(name => fs.readFileSync(path.join(folder, name), "utf8")) }
  } finally {
    fs.rmSync(home, { recursive: true })
  }
}

const others = '"a.b": {"label":"A // \\"b\\" $1 & \\\\n", "action":"echo {"}'

test("the menu gets Widgets once, and what was there stays", () => {
  for (const before of [null, "{\n}\n", "{}", "{\n  // Fields: {\n}\n", `// mine {\n{\n  // note\n  ${others},\n}\n`, `{ ${others} }`, `{${others}}`, `  {\n${others}\n}`]) {
    const { after, backups } = start(before)
    const { "appearance.wichy": entry, ...rest } = parse(after)
    assert.equal(entry.label, "Widgets", after)
    assert.match(entry.when, /any\(\.plugins\[\]\?; \.id == "io\.github\.carlthegreatt\.wichy"\)/)
    assert.deepEqual(rest, before ? parse(before) : {})
    assert.equal(after.split("appearance.wichy").length, 2)
    assert.deepEqual(backups, before === null ? [] : [before])
    if (before?.includes("// note")) assert.ok(after.startsWith("// mine {\n{\n") && after.endsWith(`  // note\n  ${others},\n}\n`))
  }
})
test("a broken menu, or one that has Wichy, is left alone", () => {
  for (const before of ["{ broken", "", "[]", '{\n  "my.own": {"label":"W","action":"omarchy-shell io.github.carlthegreatt.wichy edit"}\n}'])
    assert.deepEqual(start(before), { after: before, backups: [] })
})
test("an entry that the user removes stays gone", () => {
  assert.equal(start("{\n}\n", menu => fs.writeFileSync(menu, "{\n}\n")).after, "{\n}\n")
})
