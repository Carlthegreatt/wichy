// `wichy run`: the app entry, with a stand-in for the host.
const test = require("node:test"), assert = require("node:assert"), fs = require("node:fs"), os = require("node:os"), path = require("node:path")
const { execFileSync } = require("node:child_process")

test("the app entry is made once, and stays gone when removed", () => {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "wichy-"))
  try {
    fs.writeFileSync(path.join(home, "setpriv"), "#!/bin/sh\n", { mode: 0o755 })
    const run = () => execFileSync(path.join(__dirname, "../wichy"), ["run"],
      { env: { PATH: home + ":" + process.env.PATH, HOME: home, XDG_RUNTIME_DIR: home } })
    const entry = path.join(home, ".local/share/applications/io.github.carlthegreatt.wichy.desktop")
    run()
    assert.match(fs.readFileSync(entry, "utf8"), /^Name=Widgets$/m) // what people search for
    const [, icon, program] = /^Icon=(.*)\nExec="(.*)" open$/m.exec(fs.readFileSync(entry, "utf8"))
    fs.accessSync(icon)
    fs.accessSync(program, fs.constants.X_OK)
    fs.rmSync(entry)
    run()
    assert.equal(fs.existsSync(entry), false)
  } finally {
    fs.rmSync(home, { recursive: true })
  }
})
