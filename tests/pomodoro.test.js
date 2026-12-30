// Run: node --test tests/pomodoro.test.js
const { test } = require("node:test"), assert = require("node:assert")
const P = require("../widgets/pomodoro/Pomodoro.js")
const prefs = { focus: 25, shortBreak: 5, longBreak: 15, rounds: 4, autoStart: false }, MIN = 60000

test("a cycle: four focus sessions, a long break after the last", () => {
  let timer = P.fresh(), now = 1000
  const phases = []
  for (let i = 0; i < 9; i++) {
    phases.push(timer.phase + timer.round)
    timer = P.toggle(timer, prefs, now)
    now = timer.endsAt
    timer = P.finish(timer, prefs, now, "d1")
    assert.equal(timer.endsAt, 0)
  }
  assert.deepEqual(phases, ["focus0", "shortBreak1", "focus1", "shortBreak2", "focus2", "shortBreak3", "focus3", "longBreak4", "focus0"])
  assert.equal(P.today(timer, "d1"), 5)
  assert.equal(P.today(timer, "d2"), 0)
})

test("pause keeps the time, reset puts it back, a second reset starts the cycle over", () => {
  let timer = P.toggle({ ...P.fresh(), round: 2 }, prefs, 0)
  timer = P.toggle(timer, prefs, 10 * MIN)
  assert.equal(P.remaining(timer, prefs, 99 * MIN), 15 * MIN)
  assert.equal(P.toggle(timer, prefs, 100 * MIN).endsAt, 115 * MIN)
  timer = P.reset(timer)
  assert.deepEqual([P.remaining(timer, prefs, 0), timer.round], [25 * MIN, 2])
  assert.equal(P.reset(timer).round, 0)
})

test("finishing happens once, on time, and starts the next only when asked and awake", () => {
  const auto = { ...prefs, autoStart: true }, timer = P.toggle(P.fresh(), prefs, 0), end = timer.endsAt
  assert.equal(P.finish(timer, prefs, end - 1, "d"), timer)
  const next = P.finish(timer, auto, end, "d")
  assert.equal(next.endsAt, end + 5 * MIN)
  assert.equal(P.finish(next, auto, end, "d"), next)
  assert.equal(P.finish(timer, auto, end + 60 * MIN, "d").endsAt, 0)
})

test("skip keeps it running or paused, and does not count", () => {
  const next = P.skip(P.toggle(P.fresh(), prefs, 0), prefs, MIN)
  assert.deepEqual([next.phase, next.round, next.endsAt, next.today], ["shortBreak", 1, 6 * MIN, 0])
  assert.equal(P.skip(P.fresh(), prefs, 0).endsAt, 0)
})

test("a file that is not a timer is never taken for a new one", () => {
  for (const raw of ["{", "[]", "null", "3", "{}", '{"phase":"nap","round":0,"endsAt":0,"left":null,"day":"","today":0}',
    '{"phase":"focus","round":0,"endsAt":"x","left":null,"day":"","today":0}']) assert.equal(P.parse(raw), null, raw)
  assert.deepEqual(P.parse(" \n"), P.fresh())
  assert.deepEqual(P.parse(JSON.stringify(P.fresh())), P.fresh())
})

test("the clock shows over a timer that goes on, also for a file from before the clock", () => {
  const { clock, ...old } = P.toggle(P.fresh(), prefs, 0), timer = P.toggleClock(P.parse(JSON.stringify(old)))
  assert.deepEqual(timer, { ...old, clock: true })
  assert.equal(P.finish(timer, prefs, timer.endsAt, "d").clock, true)
  assert.equal(P.toggleClock(timer).clock, false)
  assert.equal(P.parse(JSON.stringify({ ...old, clock: "yes" })), null)
  assert.deepEqual(P.clockDigits(new Date(2026, 0, 1, 9, 5)), [0, 9, 0, 5])
})

test("digits", () => {
  assert.deepEqual(P.digits(25 * MIN), [2, 5, 0, 0])
  assert.deepEqual(P.digits(59001), [0, 1, 0, 0])
  assert.deepEqual(P.digits(1e9), [9, 9, 5, 9])
  assert.ok(P.GLYPHS.every(glyph => /^[#.]{15}$/.test(glyph)))
})
