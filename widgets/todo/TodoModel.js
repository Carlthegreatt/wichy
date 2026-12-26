// Pure logic for the carl.todo plugin: document shape, task mutations, and
// the queries the bar and panel render from. No QML or IO here, so the same
// functions can be exercised from a plain JS test.

var VERSION = 1

function emptyDoc() {
  return { version: VERSION, tasks: [] }
}

function normalizeText(text) {
  return String(text === undefined || text === null ? "" : text).trim()
}

// Tolerant load: anything that is not a well-formed version-1 document with a
// tasks array becomes an empty list rather than throwing inside a binding.
function parseDoc(raw) {
  if (raw === undefined || raw === null) return emptyDoc()
  var text = String(raw).trim()
  if (text.length === 0) return emptyDoc()

  var parsed
  try {
    parsed = JSON.parse(text)
  } catch (error) {
    return emptyDoc()
  }

  if (!parsed || parsed.version !== VERSION || !Array.isArray(parsed.tasks)) return emptyDoc()

  var tasks = []
  for (var i = 0; i < parsed.tasks.length; i++) {
    var task = parsed.tasks[i]
    if (!task || typeof task !== "object") continue
    var label = normalizeText(task.text)
    if (label.length === 0) continue
    tasks.push({
      id: String(task.id || makeId(i)),
      text: label,
      done: task.done === true,
      createdAt: Number(task.createdAt) || 0,
      completedAt: task.completedAt === undefined || task.completedAt === null
        ? null
        : Number(task.completedAt) || 0
    })
  }
  return { version: VERSION, tasks: tasks }
}

function serializeDoc(doc) {
  var safe = doc && Array.isArray(doc.tasks) ? doc : emptyDoc()
  return JSON.stringify({ version: VERSION, tasks: safe.tasks }, null, 2) + "\n"
}

// Monotonic-enough id for a single-user list: time plus a counter so two tasks
// added in the same millisecond still differ.
var counter = 0
function makeId(now) {
  counter = (counter + 1) % 100000
  return String(Number(now) || Date.now()) + "-" + counter
}

function findIndex(doc, id) {
  if (!doc || !Array.isArray(doc.tasks)) return -1
  var key = String(id)
  for (var i = 0; i < doc.tasks.length; i++) {
    if (String(doc.tasks[i].id) === key) return i
  }
  return -1
}

function addTask(doc, text, now) {
  var label = normalizeText(text)
  if (label.length === 0) return null
  var base = doc && Array.isArray(doc.tasks) ? doc : emptyDoc()
  var task = {
    id: makeId(now),
    text: label,
    done: false,
    createdAt: Number(now) || Date.now(),
    completedAt: null
  }
  return { version: VERSION, tasks: base.tasks.concat([task]) }
}

function toggleTask(doc, id, now) {
  var index = findIndex(doc, id)
  if (index === -1) return doc
  var tasks = doc.tasks.slice()
  var current = tasks[index]
  var done = !current.done
  tasks[index] = {
    id: current.id,
    text: current.text,
    done: done,
    createdAt: current.createdAt,
    completedAt: done ? (Number(now) || Date.now()) : null
  }
  return { version: VERSION, tasks: tasks }
}

function removeTask(doc, id) {
  var index = findIndex(doc, id)
  if (index === -1) return doc
  var tasks = doc.tasks.slice()
  tasks.splice(index, 1)
  return { version: VERSION, tasks: tasks }
}

// Rewrites the text of one task in place. Blank input is ignored so an
// accidental clear-and-commit cannot silently erase a task.
function updateTask(doc, id, text) {
  var index = findIndex(doc, id)
  if (index === -1) return doc
  var label = normalizeText(text)
  if (label.length === 0) return doc
  var current = doc.tasks[index]
  if (label === current.text) return doc
  var tasks = doc.tasks.slice()
  tasks[index] = {
    id: current.id,
    text: label,
    done: current.done,
    createdAt: current.createdAt,
    completedAt: current.completedAt
  }
  return { version: VERSION, tasks: tasks }
}

function clearCompleted(doc) {
  if (!doc || !Array.isArray(doc.tasks)) return emptyDoc()
  var kept = []
  for (var i = 0; i < doc.tasks.length; i++) {
    if (!doc.tasks[i].done) kept.push(doc.tasks[i])
  }
  return { version: VERSION, tasks: kept }
}

function pendingCount(doc) {
  if (!doc || !Array.isArray(doc.tasks)) return 0
  var count = 0
  for (var i = 0; i < doc.tasks.length; i++) {
    if (!doc.tasks[i].done) count++
  }
  return count
}

function completedCount(doc) {
  if (!doc || !Array.isArray(doc.tasks)) return 0
  return doc.tasks.length - pendingCount(doc)
}

// Pending tasks keep insertion order on top; completed ones sink to the
// bottom, newest completion first, and drop out entirely when hidden.
function visibleTasks(doc, showCompleted) {
  if (!doc || !Array.isArray(doc.tasks)) return []
  var pending = []
  var completed = []
  for (var i = 0; i < doc.tasks.length; i++) {
    var task = doc.tasks[i]
    if (task.done) completed.push(task)
    else pending.push(task)
  }
  if (!showCompleted || completed.length === 0) return pending
  completed.sort(function(a, b) {
    return (Number(b.completedAt) || 0) - (Number(a.completedAt) || 0)
  })
  return pending.concat(completed)
}

if (typeof module !== "undefined") {
  module.exports = {
    VERSION: VERSION,
    emptyDoc: emptyDoc,
    normalizeText: normalizeText,
    parseDoc: parseDoc,
    serializeDoc: serializeDoc,
    makeId: makeId,
    addTask: addTask,
    toggleTask: toggleTask,
    removeTask: removeTask,
    updateTask: updateTask,
    clearCompleted: clearCompleted,
    pendingCount: pendingCount,
    completedCount: completedCount,
    visibleTasks: visibleTasks
  }
}
