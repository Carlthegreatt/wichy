// Run: node --test tests/year-dots.test.js
const { test } = require("node:test"), assert = require("node:assert")
const { count, grid } = require("../widgets/year-dots/YearDots.js")

test("count: first and last day, leap years, and late at night", () => {
  assert.deepEqual(count(new Date(2026, 0, 1)), { year: 2026, day: 1, days: 365 })
  assert.deepEqual(count(new Date(2026, 11, 31, 23, 59)), { year: 2026, day: 365, days: 365 })
  assert.deepEqual(count(new Date(2028, 11, 31)), { year: 2028, day: 366, days: 366 })
  assert.equal(count(new Date(2026, 6, 1, 0, 30)).day, 182)
})

test("grid: every dot fits, in any size", () => {
  for (const days of [365, 366]) for (const width of [136, 224, 576, 1500]) for (const height of [0, 40, 120, 400]) {
    const { columns, pitch, height: used } = grid(days, width, height, 10)
    assert.ok(Math.abs((columns - 0.4) * pitch - width) < 1e-6)
    if (height) assert.ok(used <= height || columns === days, `${width}x${height}: ${used}`)
  }
})
