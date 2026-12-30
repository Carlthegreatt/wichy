import QtQuick
import Quickshell
import Quickshell.Io

// settings.json, shared by the timer and its settings.
FileView {
  id: file

  readonly property alias values: adapter

  path: Quickshell.env("WICHY_STORE") + "/pomodoro/settings.json"
  blockLoading: true
  blockWrites: true // or a reload undoes a quick second change
  atomicWrites: true
  watchChanges: true
  printErrors: false // absent until the first change
  onFileChanged: reload()

  JsonAdapter {
    id: adapter
    // Minutes, named after the phases in Pomodoro.js.
    property int focus: 25
    property int shortBreak: 5
    property int longBreak: 15
    property int rounds: 4 // focus sessions before the long break
    property bool autoStart: false
    property bool sound: true
  }
}
