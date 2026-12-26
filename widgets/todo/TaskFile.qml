import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "TodoModel.js" as TodoModel

// The task file, and the settings that name it. Every change starts from what is on disk,
// since each monitor's widget, the settings and other programs may write it too.
Scope {
  id: root

  readonly property string folder: Quickshell.env("WICHY_STORE") + "/todo"
  readonly property var options: TodoModel.parseOptions(settingsFile.text)
  readonly property string path: TodoModel.taskPath(options, Quickshell.env("HOME"), Quickshell.env("XDG_STATE_HOME"))
  property var doc: TodoModel.emptyDoc() // as last read
  property string problem: ""

  // Returns the document on disk, or null when it must not be written over.
  function read() {
    var next = null
    if (path !== "") {
      reader.error = -1
      reader.reload()
      reader.waitForJob()
      var text = reader.text()
      if (reader.error === -1) next = TodoModel.parseDoc(text)
      else if (reader.error === FileViewError.FileNotFound) next = TodoModel.emptyDoc()
    }
    problem = next ? ""
      : path ? "Can't read " + path + ", so it is left as it is."
      : "Check " + folder + "/settings.json: \"file\" must start with / or ~/"
    show(next || TodoModel.emptyDoc())
    return next
  }

  function show(next) {
    if (TodoModel.serializeDoc(next) !== TodoModel.serializeDoc(doc)) doc = next
  }

  // `op` gets the document and returns the changed one, or null for nothing to do.
  function change(op) {
    var current = read()
    var next = current && op(current)
    if (!next) return false
    reader.saved = true
    reader.setText(TodoModel.serializeDoc(next))
    reader.waitForJob()
    if (!reader.saved) {
      problem = "Can't save " + path
      return false
    }
    show(next)
    return true
  }

  function setOption(key, value) {
    settingsFile.reread()
    if (!options) return read() // broken: writing would drop what it says
    var next = Object.assign({}, options)
    next[key] = value
    writer.setText(JSON.stringify(next, null, 2) + "\n")
    settingsFile.reread()
  }

  function watch() {
    watcher.reload()
    read()
  }

  onPathChanged: Qt.callLater(watch)
  Component.onCompleted: {
    read()
    makeFolders.running = true
  }

  property WatchedFile settingsFile: WatchedFile { path: root.folder + "/settings.json" }

  property FileView writer: FileView {
    path: root.folder + "/settings.json"
    preload: false
    atomicWrites: true
    blockWrites: true
  }

  property FileView reader: FileView {
    property int error: -1
    property bool saved: true
    path: root.path
    preload: false
    blockAllReads: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    onLoadFailed: code => error = code
    onSaveFailed: saved = false
  }

  property FileView watcher: FileView {
    path: root.path
    preload: false
    watchChanges: true
    printErrors: false
    onFileChanged: root.watch()
  }

  // A file cannot be watched for before its folder exists.
  property Process makeFolders: Process {
    command: ["mkdir", "-p", root.folder, root.path.slice(0, root.path.lastIndexOf("/")) || root.folder]
    onExited: {
      root.settingsFile.reread()
      root.watch()
    }
  }
}
