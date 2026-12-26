// Run: node --test tests/tty-clock.test.js   (needs tty-clock, takes a minute)
const { test, describe } = require("node:test"), assert = require("node:assert"), { spawn, spawnSync } = require("node:child_process")
const S = require("../widgets/tty-clock/Screen.js")

const glyphs = ["###,# #,# #,# #,###", " ##, ##, ##, ##, ##", "###,  #,###,#  ,###", "###,  #,###,  #,###", "# #,# #,###,  #,  #",
  "###,#  ,###,  #,###", "###,#  ,###,# #,###", "###,  #,  #,  #,  #", "###,# #,###,# #,###", "###,# #,###,  #,###"]

function read(screen) {
  const digit = x => [1, 2, 3, 4, 5].map(y => [0, 2, 4].map(dx => screen.cells[y * S.COLUMNS + x + dx] === "█" ? "#" : " ").join("")).join()
  return [1, 8, 20, 27].map(x => glyphs.findIndex(g => g === digit(x) || (g[0] === " " && digit(x) === "  #,  #,  #,  #,  #")))
}

// Every zone turns a different minute, so one real minute covers many digit changes.
describe("minute change", { concurrency: true, skip: spawnSync("which", ["tty-clock"]).status !== 0 }, () => { for (let i = 0; i < 12; i++) test("zone " + i, async () => {
  const offset = i * 119 + 7
  const zone = `XXX-${Math.floor(offset / 60)}:${String(offset % 60).padStart(2, "0")}`
  const clock = spawn("script", ["-qefc", `stty rows ${S.ROWS} cols ${S.COLUMNS}; exec tty-clock -nD`, "/dev/null"], { env: { ...process.env, TERM: "ansi.sys", TZ: zone } })
  const screen = S.create()
  let rest = ""
  clock.stdout.on("data", data => {
    const parts = (rest + data).split("\x1b[")
    rest = parts.pop()
    parts.forEach(part => S.feed(screen, part))
  })
  const check = () => {
    const local = new Date(Date.now() + offset * 60000).toISOString()
    assert.deepEqual(read(screen), [11, 12, 14, 15].map(n => Number(local[n])), zone + "\n" + screen.cells.join("").match(/.{35}/g).join("\n"))
    assert.match(screen.cells.join(""), /^[ █]+$/) // no date
    assert.equal(S.runs(screen).reduce((sum, r) => sum + r.length, 0), screen.cells.filter(c => c === "█").length)
  }
  const wait = ms => new Promise(done => setTimeout(done, ms))
  try {
    const left = 60000 - Date.now() % 60000
    if (left < 5000) await wait(left + 100)
    await wait(2500)
    check()
    await wait(60000 - Date.now() % 60000 + 2500)
    check()
  } finally { clock.stdin.end(); clock.kill() }
}) })
