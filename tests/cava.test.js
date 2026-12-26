// Run: node --test tests/cava.test.js
const { test } = require("node:test"), assert = require("node:assert"), { readFileSync } = require("node:fs")
const widget = __dirname + "/../widgets/cava/"
const qml = readFileSync(widget + "Widget.qml", "utf8"), conf = readFileSync(widget + "cava.conf", "utf8")
const line = name => new RegExp(`readonly property \\w+ ${name}: (.*?)(?: //.*)?$`, "m").exec(qml)[1]

test("bars stay visible and inside, down to the narrowest widget with large text", () => {
  const bars = Number(line("barCount"))
  assert.equal(bars, Number(/^bars = (\d+)/m.exec(conf)[1]))
  for (const width of [100, 116, 576]) for (const space of [3, 5, 8]) {
    const gap = new Function("Math", "Style", "width", "barCount", `return ${line("gap")}`)(Math, { space: () => space }, width, bars)
    const barWidth = new Function("Math", "width", "barCount", "gap", `return ${line("barWidth")}`)(Math, width, bars, gap)
    assert.ok(barWidth >= 1 && bars * barWidth + (bars - 1) * gap <= width, `${width} ${space}: ${barWidth} ${gap}`)
  }
})

test("listens to what the speakers play, never the microphone", () => {
  assert.match(conf, /^method = pipewire$/m)
  assert.match(conf, /^source = auto$/m)
})
