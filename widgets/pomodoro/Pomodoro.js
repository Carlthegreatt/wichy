// The timer's rules, and the shapes of tty-clock's digits. No QML in here, so node can test it.
// A timer is { phase, round, endsAt, left, day, today, clock }. Times are in ms:
//   round   focus sessions done since the last long break
//   endsAt  when it runs out, 0 while it is not running
//   left    what is left while paused, null for the full time
//   today   focus sessions finished on `day`
//   clock   whether the time of day shows in place of the timer, which goes on

var NAMES = { focus: "Focus", shortBreak: "Short break", longBreak: "Long break" }

// 3 by 5 cells each, row by row.
var GLYPHS = ["####.##.##.####", "..#..#..#..#..#", "###..#####..###", "###..####..####", "#.##.####..#..#",
  "####..###..####", "####..####.####", "###..#..#..#..#", "####.#####.####", "####.####..####"]

function fresh() {
  return { phase: "focus", round: 0, endsAt: 0, left: null, day: "", today: 0, clock: false }
}

// null for a text that is not a timer, which must not be written over.
function parse(text) {
  if (!text.trim()) return fresh()
  try { var timer = JSON.parse(text) } catch (error) { return null }
  var count = value => Number.isInteger(value) && value >= 0
  var valid = timer && Object.keys(NAMES).includes(timer.phase) && count(timer.round) && count(timer.endsAt)
    && (timer.left === null || count(timer.left)) && typeof timer.day === "string" && count(timer.today)
    && ["boolean", "undefined"].includes(typeof timer.clock) // files from before the clock have none
  return valid ? timer : null
}

function minutes(phase, prefs) {
  return Math.max(1, Math.min(99, prefs[phase])) // settings.json can be edited by hand
}

function remaining(timer, prefs, now) {
  if (timer.endsAt) return Math.max(0, timer.endsAt - now)
  return timer.left ?? minutes(timer.phase, prefs) * 60000
}

function digits(ms) {
  var seconds = Math.min(99 * 60 + 59, Math.ceil(ms / 1000))
  return [Math.floor(seconds / 600), Math.floor(seconds / 60) % 10, Math.floor(seconds % 60 / 10), seconds % 10]
}

function clockDigits(date) {
  var hours = date.getHours(), minutes = date.getMinutes()
  return [Math.floor(hours / 10), hours % 10, Math.floor(minutes / 10), minutes % 10]
}

function toggleClock(timer) {
  return Object.assign({}, timer, { clock: !timer.clock })
}

function toggle(timer, prefs, now) {
  var left = remaining(timer, prefs, now)
  return Object.assign({}, timer, timer.endsAt ? { endsAt: 0, left: left } : { endsAt: now + left, left: null })
}

// Puts the time back. When there is nothing to put back, starts over at the first focus session.
function reset(timer) {
  var untouched = !timer.endsAt && timer.left === null
  return Object.assign({}, timer, { endsAt: 0, left: null }, untouched ? { phase: "focus", round: 0 } : {})
}

function advance(timer, prefs, now, running) {
  var focused = timer.phase === "focus"
  var round = focused ? timer.round + 1 : timer.phase === "longBreak" ? 0 : timer.round
  var phase = !focused ? "focus" : round >= prefs.rounds ? "longBreak" : "shortBreak"
  return Object.assign({}, timer, { phase: phase, round: round, left: null, endsAt: running ? now + minutes(phase, prefs) * 60000 : 0 })
}

// A skipped focus session moves the rounds on, but is not counted for today.
function skip(timer, prefs, now) {
  return advance(timer, prefs, now, timer.endsAt > 0)
}

// Returns the same timer when it has not run out, as when the copy on another monitor was first.
function finish(timer, prefs, now, day) {
  if (!timer.endsAt || now < timer.endsAt) return timer
  var awake = now - timer.endsAt < 60000 // after a suspend or a shutdown, wait for the user
  var next = advance(timer, prefs, now, prefs.autoStart && awake)
  if (timer.phase === "focus") Object.assign(next, { day: day, today: today(timer, day) + 1 })
  return next
}

function today(timer, day) {
  return timer.day === day ? timer.today : 0
}

if (typeof module !== "undefined") module.exports = { NAMES, GLYPHS, fresh, parse, remaining, digits, clockDigits, toggleClock, toggle, reset, skip, finish, today }
