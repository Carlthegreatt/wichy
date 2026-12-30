// Where widgets go. A layout is a list of stacks: columns of widgets that push each other down as they grow.
// Stack: { edge: "left" | "right", x: distance from that edge, y: distance from the top, width: 0 for the default, widgets: [id] }
// Metrics (m): { width, height, column, gap, margin } of the usable screen, in pixels.

var GRID = 8
var SNAP = 16
var MIN_WIDTH = 160
var MIN_HEIGHT = 64

// null when the text is not a layout, so a broken file is never mistaken for an empty one.
function parse(raw) {
  var stacks
  try {
    stacks = JSON.parse(raw).stacks
  } catch (error) {
    return null
  }
  if (!Array.isArray(stacks)) return null
  var seen = {}
  return stacks.filter(s => s && Array.isArray(s.widgets)).map(s => ({
    edge: s.edge === "left" ? "left" : "right",
    x: Math.max(0, Number(s.x) || 0),
    y: Math.max(0, Number(s.y) || 0),
    width: s.width > 0 ? Math.max(MIN_WIDTH, Number(s.width)) : 0,
    widgets: s.widgets.filter(id => typeof id === "string" && !seen[id] && (seen[id] = true))
  })).filter(s => s.widgets.length)
}

// The layouts of a workspace that Super + L goes through.
var LAYOUTS = ["floating", "tiled", "scrolling"]

// What the layout file holds besides the stacks. hiddenOn: workspaces 1-10 to stay off, hideIn: LAYOUTS in which
// a workspace with an open window hides them, fixedHeights: by widget id, for those that no longer pick their own.
function parseRules(raw) {
  var saved = JSON.parse(raw)
  var fixedHeights = {}
  for (var id in saved.fixedHeights) if (saved.fixedHeights[id] > 0) fixedHeights[id] = Math.max(MIN_HEIGHT, Number(saved.fixedHeights[id]))
  return {
    hiddenOn: Array.isArray(saved.hiddenOn) ? saved.hiddenOn.filter(slot => Number.isInteger(slot)) : [],
    // emptyOnly: how this was saved when it was one switch.
    hideIn: LAYOUTS.filter(layout => Array.isArray(saved.hideIn) ? saved.hideIn.includes(layout) : saved.emptyOnly === true),
    fixedHeights: fixedHeights
  }
}

// Hyprland numbers workspaces in a block of ten per monitor (1-10, 11-20), which the bar shows as 1-10 on each.
function shows(rules, workspace, windows, layout) {
  return !(workspace > 0 && rules.hiddenOn.includes((workspace - 1) % 10 + 1)) && !(windows > 0 && (rules.hideIn.length === LAYOUTS.length || rules.hideIn.includes(layout)))
}

function toggle(rules, slot) {
  var hidden = rules.hiddenOn.includes(slot) ? rules.hiddenOn.filter(other => other !== slot) : rules.hiddenOn.concat(slot)
  return Object.assign({}, rules, { hiddenOn: hidden.sort((a, b) => a - b) })
}

// "always" stands for every layout.
function toggleHide(rules, layout) {
  var next = layout === "always" ? (rules.hideIn.length < LAYOUTS.length ? LAYOUTS : [])
    : LAYOUTS.filter(other => rules.hideIn.includes(other) !== (other === layout))
  return Object.assign({}, rules, { hideIn: next })
}

// Reads lines of "<workspace id> <mode>". Hyprland has several tiled layouts, so whatever is not another mode is tiled.
function parseLayouts(text) {
  var layouts = {}
  text.trim().split("\n").forEach(line => {
    var [id, mode] = line.split(" ")
    layouts[id] = LAYOUTS.includes(mode) ? mode : "tiled"
  })
  return layouts
}

function widthOf(stack, m) {
  return stack && stack.width || m.column
}

function clamp(value, max) {
  return Math.max(0, Math.min(value, Math.max(0, max)))
}

// Where a stack shows: as saved, but moved to fit a screen smaller than the one it was placed on.
function fit(stack, height, m) {
  return { x: clamp(stack.x, m.width - widthOf(stack, m)), y: clamp(stack.y, m.height - height) }
}

// Every widget's rectangle on the screen.
function place(stacks, heights, m) {
  var out = []
  stacks.forEach((stack, s) => {
    var width = widthOf(stack, m)
    var tall = stack.widgets.map(id => heights[id] || 0).filter(height => height > 0) // QML's Column skips the others too
    var spot = fit(stack, tall.reduce((sum, height) => sum + height + m.gap, -m.gap), m)
    var y = spot.y
    stack.widgets.forEach((id, index) => {
      var height = heights[id] || 0
      out.push({ id: id, stack: s, index: index, edge: stack.edge, x: stack.edge === "right" ? m.width - spot.x - width : spot.x, y: y, width: width, height: height })
      if (height > 0) y += height + m.gap
    })
  })
  return out
}

function snap(value, lines) {
  var near = lines.reduce((best, line) => Math.abs(value - line) < Math.abs(value - best) ? line : best)
  return Math.abs(value - near) <= SNAP ? near : Math.round(value / GRID) * GRID
}

// Lines a widget up on one axis with the nearest start, end or center of any span ({ from, size }),
// or with only some of those when the span has parts (0: start, 1: end, 0.5: center).
// guide: where that line is, null when nothing is near.
function align(value, size, spans, max) {
  var best = { distance: SNAP + 1, value: Math.round(value / GRID) * GRID, guide: null }
  for (var span of spans) {
    for (var part of span.parts || [0, 1, 0.5]) {
      var guide = span.from + span.size * part
      var distance = Math.abs(guide - size * part - value)
      if (distance < best.distance) best = { distance: distance, value: Math.round(guide - size * part), guide: guide }
    }
  }
  var kept = clamp(best.value, max - size)
  return { value: kept, guide: kept === best.value ? best.guide : null }
}

// The placed widgets that something at y, this tall, is side by side with.
function beside(placed, y, height) {
  return placed.filter(p => p.y < y + height && p.y + p.height > y)
}

// Where a widget held at x, y would land: { stack, index, x, y, width } in a stack,
// or { x, y, guideX, guideY } on its own, lined up with the widgets anywhere on the screen and with its margins,
// or one gap to the left or right of a widget it is beside.
function target(stacks, heights, m, id, x, y) {
  var placed = place(stacks, heights, m)
  var height = heights[id] || 0
  var width = widthOf(stacks.find(s => s.widgets.includes(id)), m)
  var self = placed.find(p => p.id === id)
  var others = placed.filter(p => p.id !== id)
  for (var s = 0; s < stacks.length; s++) {
    var column = others.filter(p => p.stack === s)
    if (!column.length || Math.abs(x + width / 2 - column[0].x - column[0].width / 2) >= column[0].width / 2) continue
    var last = column[column.length - 1]
    var top = placed.find(p => p.stack === s).y
    if (y + height < top || y > last.y + last.height + 40) continue
    // The leading edge decides: the bottom one against widgets below its old place, else the top one.
    var index = column.filter(p => p.y + p.height / 2 < (self && self.stack === s && p.index > self.index ? y + height : y)).length
    return { stack: s, index: index, width: column[0].width, x: column[0].x, y: index < column.length ? column[index].y - m.gap / 2 : last.y + last.height + m.gap / 2 }
  }
  var sides = [].concat(...beside(others, y, height).map(p => [{ from: p.x + p.width + m.gap, size: 0, parts: [0] }, { from: p.x - m.gap, size: 0, parts: [1] }])) // QML has no flatMap
  var across = align(x, width, [{ from: m.margin, size: m.width - 2 * m.margin }].concat(others.map(p => ({ from: p.x, size: p.width })), sides), m.width)
  var down = align(y, height, [{ from: m.margin, size: m.height - 2 * m.margin }].concat(others.map(p => ({ from: p.y, size: p.height }))), m.height)
  return { x: across.value, y: down.value, guideX: across.guide, guideY: down.guide }
}

function remove(stacks, id) {
  return stacks.map(s => Object.assign({}, s, { widgets: s.widgets.filter(w => w !== id) })).filter(s => s.widgets.length)
}

// Moves a widget, or adds one that is not placed yet.
function drop(stacks, heights, m, id, x, y) {
  var to = target(stacks, heights, m, id, x, y)
  if (to.stack === undefined) {
    var from = stacks.find(s => s.widgets.includes(id))
    var width = widthOf(from, m)
    var right = to.x + width / 2 > m.width / 2
    return remove(stacks, id).concat([{ edge: right ? "right" : "left", x: Math.round(right ? m.width - to.x - width : to.x), y: Math.round(to.y), width: from ? from.width : 0, widgets: [id] }])
  }
  return stacks.map((s, i) => {
    var widgets = s.widgets.filter(w => w !== id)
    if (i === to.stack) widgets.splice(to.index, 0, id)
    return Object.assign({}, s, { widgets: widgets })
  }).filter(s => s.widgets.length)
}

// Drags the inner bottom corner of a placed widget by dx, dy: the width is its whole stack's, the height its own.
// They snap to the other stacks: the width to theirs or to one gap away, the height to where their widgets end.
function resize(stacks, heights, rules, m, from, dx, dy) {
  var stack = stacks[from.stack]
  var others = place(stacks, heights, m).filter(p => p.stack !== from.stack)
  var right = from.edge === "right"
  var edgeGap = right ? m.width - from.x - from.width : from.x
  var reach = beside(others, from.y, from.height).map(p => right ? from.x + from.width - p.x - p.width - m.gap : p.x - m.gap - from.x)
  var widths = [from.width, m.column].concat(stacks.map(s => widthOf(s, m)), reach)
  var width = Math.max(MIN_WIDTH, Math.min(snap(from.width + (right ? -dx : dx), widths), m.width - edgeGap))
  var height = Math.max(MIN_HEIGHT, Math.min(snap(from.height + dy, [from.height].concat(others.map(p => p.y + p.height - from.y))), m.height - from.y))
  return {
    stacks: stacks.map(s => s === stack ? Object.assign({}, s, { width: width === m.column ? 0 : width }) : s),
    rules: height === from.height ? rules : fixHeight(rules, from.id, height)
  }
}

function fixHeight(rules, id, height) {
  return Object.assign({}, rules, { fixedHeights: Object.assign({}, rules.fixedHeights, { [id]: height }) })
}

function resetSize(stacks, rules, id) {
  return {
    stacks: stacks.map(s => s.widgets.includes(id) ? Object.assign({}, s, { width: 0 }) : s),
    rules: fixHeight(rules, id, 0)
  }
}

if (typeof module !== "undefined") module.exports = { parse: parse, fit: fit, parseRules: parseRules, shows: shows, toggle: toggle, toggleHide: toggleHide, parseLayouts: parseLayouts, place: place, target: target, remove: remove, drop: drop, resize: resize, resetSize: resetSize }
