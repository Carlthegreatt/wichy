// Run: node --test tests/
const test = require("node:test"), assert = require("node:assert"), L = require("../host/Layout.js")

const m = { width: 1536, height: 840, column: 275, gap: 11, margin: 22 }
const heights = { todo: 72, pipes: 183, clock: 141, note: 100 }
const stacks = () => [{ edge: "right", x: 22, y: 22, width: 0, widgets: ["todo", "pipes", "clock"] }]
const order = s => s.map(x => x.widgets.join())

test("stacked widgets follow each other's height", () => {
  assert.deepEqual(L.place(stacks(), heights, m).map(p => [p.x, p.y]), [[1239, 22], [1239, 105], [1239, 299]])
  assert.equal(L.place(stacks(), { ...heights, todo: 172 }, m)[1].y, 205)
})
test("a broken file is not an empty layout", () => {
  for (const raw of ["", "{", "[]", "null", '{"stacks":3}']) assert.equal(L.parse(raw), null)
  assert.deepEqual(L.parse('{"stacks":[]}'), [])
})
test("parsing repairs odd values and drops duplicates", () => {
  assert.deepEqual(L.parse('{"stacks":[null,{"edge":"up","x":-5,"y":"a","widgets":["a",1,"a"]},{"widgets":["a"]}]}'),
    [{ edge: "right", x: 0, y: 0, width: 0, widgets: ["a"] }])
})
test("reorders inside a stack", () => {
  assert.deepEqual(order(L.drop(stacks(), heights, m, "clock", 1239, 0)), ["clock,todo,pipes"])
  assert.deepEqual(order(L.drop(stacks(), heights, m, "todo", 1239, 400)), ["pipes,clock,todo"])
  assert.deepEqual(L.drop(stacks(), heights, m, "pipes", 1239, 105), stacks()) // put back where it was
})
test("dragging out makes a stack that remembers its nearest edge", () => {
  const out = L.drop(stacks(), heights, m, "pipes", 300, 200)
  assert.deepEqual(order(out), ["todo,clock", "pipes"])
  assert.deepEqual(out[1], { edge: "left", x: 304, y: 200, width: 0, widgets: ["pipes"] })
})
test("joins another stack, and an emptied one goes away", () => {
  const two = L.drop(stacks(), heights, m, "pipes", 300, 200)
  assert.deepEqual(order(L.drop(two, heights, m, "pipes", 1200, 90)), ["todo,pipes,clock"])
})
test("snaps to the margins and stays on the screen", () => {
  const at = (x, y) => { const s = L.drop([], heights, m, "note", x, y)[0]; return [s.edge, s.x, s.y] }
  assert.deepEqual(at(30, 15), ["left", 22, 22])
  assert.deepEqual(at(5000, 5000), ["right", 0, 740])
  assert.deepEqual(at(-90, -90), ["left", 0, 0])
})
test("adding twice at one spot stacks instead of overlapping", () => {
  let s = L.drop([], {}, m, "a", 630, 200)
  s = L.drop(s, {}, m, "b", 630, 200)
  assert.equal(s.length, 1)
})
test("remove", () => assert.deepEqual(order(L.remove(stacks(), "pipes")), ["todo,clock"]))

test("shows on the chosen workspaces, numbered 1-10 on every monitor", () => {
  const rules = L.parseRules('{"stacks":[],"hiddenOn":[2,10,"x"]}')
  assert.deepEqual(rules, { hiddenOn: [2, 10], hideIn: [], fixedHeights: {} })
  assert.deepEqual([1, 2, 10, 11, 12, 20, 21, -98].map(id => L.shows(rules, id, 3)), [true, false, false, true, false, false, true, true])
  assert.deepEqual(L.toggle(L.toggle(rules, 1), 10).hiddenOn, [1, 2])
})
test("can hide while a window is open, on workspaces with the chosen layouts", () => {
  const rules = L.parseRules('{"stacks":[],"hideIn":["scrolling","tiled","x"]}')
  assert.deepEqual(rules.hideIn, ["tiled", "scrolling"])
  assert.deepEqual(["floating", "tiled", "scrolling", undefined].map(layout => L.shows(rules, 1, 1, layout)), [true, false, false, true])
  assert.equal(L.shows(rules, 1, 0, "tiled"), true)
})
test("always is every layout, also for the switch this used to be", () => {
  const all = L.parseRules('{"stacks":[],"emptyOnly":true}')
  assert.deepEqual(all.hideIn, ["floating", "tiled", "scrolling"])
  assert.equal(L.shows(all, 1, 1, undefined), false) // a layout that is not known yet
  assert.deepEqual(L.toggleHide(all, "always").hideIn, [])
  assert.deepEqual(L.toggleHide(all, "floating").hideIn, ["tiled", "scrolling"])
  assert.deepEqual(L.toggleHide(L.toggleHide(all, "floating"), "always").hideIn, all.hideIn)
  assert.deepEqual(L.toggleHide(L.toggleHide(all, "always"), "scrolling").hideIn, ["scrolling"])
})
test("reads layouts, with Hyprland's own names as tiled", () => {
  assert.deepEqual(L.parseLayouts("1 floating\n2 scrolling\n3 dwindle\n14 master\n"), { 1: "floating", 2: "scrolling", 3: "tiled", 14: "tiled" })
})
test("a layout saved before these rules shows everywhere", () => assert.equal(L.shows(L.parseRules('{"stacks":[]}'), 5, 9), true))

const rules = { hiddenOn: [], hideIn: [], fixedHeights: {} }
const pull = (id, dx, dy, from = stacks()) => L.resize(from, heights, rules, m, L.place(from, heights, m).find(p => p.id === id), dx, dy)
test("a corner drag widens the whole stack away from its edge", () => {
  const { stacks: wide, rules: same } = pull("pipes", -105, 5)
  assert.equal(wide[0].width, 384)
  assert.equal(same, rules) // too little vertical movement to pin the height
  assert.deepEqual(L.place(wide, heights, m).map(p => [p.x, p.width]), [[1130, 384], [1130, 384], [1130, 384]])
  assert.equal(pull("todo", 105, 0, [{ ...stacks()[0], edge: "left" }]).stacks[0].width, 384)
  assert.equal(pull("todo", -5, 0).stacks[0].width, 0) // snaps back to the default
})
test("a corner drag sets one widget's height", () => {
  assert.deepEqual(pull("pipes", 0, 57).rules.fixedHeights, { pipes: 240 })
})
test("sizes stay usable and on the screen", () => {
  const small = pull("pipes", 9999, -9999), big = pull("pipes", -9999, 9999)
  assert.deepEqual([small.stacks[0].width, small.rules.fixedHeights.pipes], [160, 64])
  assert.deepEqual([big.stacks[0].width, big.rules.fixedHeights.pipes], [1514, 735])
})
test("resetting, and reading odd sizes", () => {
  const { stacks: s, rules: r } = pull("pipes", -105, 57), back = L.resetSize(s, r, "pipes")
  assert.deepEqual(back.stacks, stacks())
  assert.deepEqual(L.parseRules(JSON.stringify(back.rules)), rules)
  assert.deepEqual(L.parseRules('{"fixedHeights":{"a":3,"b":"x","c":200}}').fixedHeights, { a: 64, c: 200 })
  assert.deepEqual(["x", 5, 300].map(width => L.parse(JSON.stringify({ stacks: [{ width, widgets: ["a"] }] }))[0].width), [0, 160, 300])
})
test("a widget keeps its width when dragged out, and takes the column's when it joins one", () => {
  const out = L.drop(pull("pipes", -105, 0).stacks, heights, m, "pipes", 304, 200)
  assert.deepEqual(out[1], { edge: "left", x: 304, y: 200, width: 384, widgets: ["pipes"] })
  const narrow = [out[0], { ...out[1], width: 160 }]
  assert.deepEqual(L.drop(narrow, heights, m, "pipes", 1240, 90).map(s => [s.width, s.widgets.join()]), [[384, "todo,pipes,clock"]])
})

test("lines up with a widget on the other side of the screen", () => {
  // pipes: y 105 to 288, center 196.5. note: 100 tall.
  const at = (x, y) => L.target(stacks(), heights, m, "note", x, y)
  assert.deepEqual([at(400, 110).y, at(400, 110).guideY], [105, 105]) // tops
  assert.deepEqual([at(400, 192).y, at(400, 192).guideY], [188, 288]) // bottoms
  assert.deepEqual([at(400, 150).y, at(400, 150).guideY], [147, 196.5]) // centers
  assert.deepEqual([at(400, 600).y, at(400, 600).guideY, at(400, 600).guideX], [600, null, null]) // nothing near
  // Below the column, a different width: right edges.
  const narrow = stacks().concat({ edge: "left", x: 400, y: 600, width: 200, widgets: ["note"] })
  assert.deepEqual([L.target(narrow, heights, m, "note", 1320, 640).x, L.target(narrow, heights, m, "note", 1320, 640).guideX], [1314, 1514])
})
test("snaps one gap beside a widget, on either side", () => {
  const middle = [{ edge: "left", x: 600, y: 100, width: 0, widgets: ["pipes"] }] // x 600 to 875, y 100 to 283
  const at = (x, y) => { const to = L.target(middle, heights, m, "note", x, y); return [to.x, to.guideX, to.y] }
  assert.deepEqual(at(893, 104), [886, 886, 100]) // right of it, tops level
  assert.deepEqual(at(306, 104), [314, 589, 100]) // left of it
  assert.deepEqual(at(893, 600), [896, null, 600]) // not beside it
  const row = L.drop(middle, heights, m, "note", 893, 104)
  assert.deepEqual(L.place(row, heights, m).map(p => [p.id, p.x, p.y]), [["pipes", 600, 100], ["note", 886, 100]])
})
test("a corner drag snaps to the widget beside it", () => {
  const row = [{ edge: "left", x: 22, y: 100, width: 0, widgets: ["note"] }, { edge: "left", x: 408, y: 100, width: 0, widgets: ["pipes"] }]
  const { stacks: wide, rules: tall } = pull("note", 95, 90, row)
  assert.deepEqual([wide[0].width, tall.fixedHeights], [375, { note: 183 }]) // up to one gap away, and as low as it
  const mirrored = [{ ...row[0], edge: "right" }, { edge: "right", x: 408, y: 100, width: 0, widgets: ["pipes"] }]
  assert.equal(pull("note", -95, 0, mirrored).stacks[0].width, 375)
})
test("the nearest line wins, and one off the screen is ignored", () => {
  const two = [{ edge: "left", x: 22, y: 100, width: 0, widgets: ["todo"] }, { edge: "left", x: 322, y: 110, width: 0, widgets: ["clock"] }]
  assert.equal(L.target(two, heights, m, "note", 900, 109).y, 110)
  const edge = [{ edge: "left", x: 22, y: 790, width: 0, widgets: ["todo"] }]
  assert.deepEqual([L.target(edge, heights, m, "note", 900, 790).y, L.target(edge, heights, m, "note", 900, 790).guideY], [740, null])
})

test("a layout from a larger screen still fits a smaller one", () => {
  const low = [{ edge: "left", x: 1900, y: 1104, width: 0, widgets: ["todo", "clock"] }]
  assert.deepEqual(L.place(low, heights, m).map(p => [p.x, p.y]), [[1261, 616], [1261, 699]]) // 699 + 141 = 840
  const tall = [{ edge: "right", x: 22, y: 22, width: 0, widgets: ["a", "b"] }]
  assert.deepEqual(L.place(tall, { a: 600, b: 600 }, m).map(p => p.y), [0, 611]) // too tall for the screen: from the top
  assert.equal(low[0].y, 1104) // what was saved stays
})
test("a widget that is not there takes no room", () => {
  const stack = [{ edge: "right", x: 22, y: 22, width: 0, widgets: ["gone", "todo", "clock"] }]
  assert.deepEqual(L.place(stack, heights, m).map(p => p.y), [22, 22, 105])
})
