// Run: node --test tests/todo.test.js
const { test } = require("node:test"), assert = require("node:assert")
const T = require("../widgets/todo/TodoModel.js")

test("a file that cannot be read in full is never taken for an empty list", () => {
  for (const raw of ['{"version":1,"tasks":[{"te', "nonsense", "[]", "null", '{"version":2,"tasks":[]}', '{"version":1}',
    '{"version":1,"tasks":["buy milk"]}', '{"version":1,"tasks":[{"title":"buy milk"}]}']) assert.equal(T.parseDoc(raw), null, raw)
  for (const raw of ["", " \n", undefined]) assert.deepEqual(T.parseDoc(raw), T.emptyDoc())
})

test("text is stored as typed", () => {
  const doc = T.addTask(T.emptyDoc(), "  <b>Buy Milk</b> ", 1)
  assert.equal(T.parseDoc(T.serializeDoc(doc)).tasks[0].text, "<b>Buy Milk</b>")
  assert.equal(T.addTask(doc, "  ", 2), null)
})

test("tasks without an id keep the same one between reads, and a stale click does not undo", () => {
  const raw = '{"version":1,"tasks":[{"text":"a"},{"text":"b","done":true}]}'
  const [a, b] = T.parseDoc(raw).tasks
  assert.equal(T.setDone(T.parseDoc(raw), a.id, true, 5).tasks[0].done, true)
  const doc = T.parseDoc(raw)
  assert.equal(T.setDone(doc, b.id, true, 5), doc)
})

test("the task file", () => {
  const path = (raw, state) => T.taskPath(T.parseOptions(raw), "/home/u", state)
  assert.equal(path(""), "/home/u/.local/state/wichy/todo.json")
  assert.equal(path('{"file":""}', "/state"), "/state/wichy/todo.json")
  assert.equal(path('{"file":"~/a/t.json"}'), "/home/u/a/t.json")
  assert.equal(path('{"file":"/t.json"}'), "/t.json")
  for (const raw of ["{", "[]", '{"file":"t.json"}', '{"file":3}']) assert.equal(path(raw), "", raw)
})
