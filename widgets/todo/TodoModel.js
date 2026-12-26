// Pure logic for the todo list: document shape, task mutations and queries.
// No QML or IO here, so tests/todo.test.js can exercise it.

var VERSION = 1

function emptyDoc() {
  return { version: VERSION, tasks: [] }
}

function normalizeText(text) {
  return String(text === undefined || text === null ? "" : text).trim()
}

// null for anything that cannot be read in full: writing over such a file would lose tasks.
function parseDoc(raw) {
  var text = String(raw === undefined || raw === null ? "" : raw).trim()
  if (text.length === 0) return emptyDoc()

  var parsed
  try {
    parsed = JSON.parse(text)
  } catch (error) {
    return null
  }

  if (!parsed || parsed.version !== VERSION || !Array.isArray(parsed.tasks)) return null

  var tasks = []
  for (var i = 0; i < parsed.tasks.length; i++) {
    var task = parsed.tasks[i]
    if (!task || typeof task.text !== "string") return null
    var label = normalizeText(task.text)
    if (label.length === 0) continue
    tasks.push({
      // Stable across reads: a change looks the task up again in a fresh read.
      id: String(task.id || "task-" + i),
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

// settings.json, or null when it is broken.
function parseOptions(raw) {
  if (String(raw || "").trim().length === 0) return {}
  try {
    var options = JSON.parse(raw)
    return options && typeof options === "object" && !Array.isArray(options) ? options : null
  } catch (error) {
    return null
  }
}

// Where the tasks are kept, or "" when the settings do not say it clearly.
function taskPath(options, home, stateHome) {
  if (!options) return ""
  var file = options.file
  if (file === undefined || file === null || file === "") return (stateHome || home + "/.local/state") + "/wichy/todo.json"
  if (typeof file !== "string") return ""
  if (file.indexOf("~/") === 0) return home + file.slice(1)
  return file.charAt(0) === "/" ? file : ""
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

// Leaves a task that already is as asked, so a click on a stale row cannot flip it back.
function setDone(doc, id, done, now) {
  var index = findIndex(doc, id)
  if (index === -1 || doc.tasks[index].done === done) return doc
  return toggleTask(doc, id, now)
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
    parseOptions: parseOptions,
    taskPath: taskPath,
    serializeDoc: serializeDoc,
    makeId: makeId,
    addTask: addTask,
    toggleTask: toggleTask,
    setDone: setDone,
    removeTask: removeTask,
    updateTask: updateTask,
    clearCompleted: clearCompleted,
    pendingCount: pendingCount,
    completedCount: completedCount,
    visibleTasks: visibleTasks
  }
}
