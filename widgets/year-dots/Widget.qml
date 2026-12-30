import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "YearDots.js" as YearDots

// A dot for each day of the year: the past filled in, today in the accent color.
Column {
  id: root

  property real fixedHeight: 0 // set by the host once the user picks a height
  property int year: 0
  property int day: 0
  property int days: 0
  readonly property bool shown: QsWindow.window?.visible ?? false
  readonly property var grid: YearDots.grid(days, width, fixedHeight ? Math.max(1, fixedHeight - caption.height - spacing) : 0, Style.space(10))

  function update() {
    var now = YearDots.count(new Date())
    year = now.year
    days = now.days
    day = now.day
  }

  spacing: Style.space(8)
  Component.onCompleted: update()

  // Each minute, so the day is right soon after midnight and after a suspend.
  Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: root.shown; onTriggered: root.update() }

  component Label: Text {
    textFormat: Text.PlainText
    color: Util.alpha(Commons.Color.popups.text, 0.7)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  Item {
    id: caption
    width: parent.width
    height: left.implicitHeight

    Label {
      anchors { left: parent.left; right: left.left; rightMargin: Style.space(4) }
      text: root.year
      elide: Text.ElideRight
    }
    Label {
      id: left
      readonly property int count: root.days - root.day
      anchors.right: parent.right
      text: count === 0 ? "Last day" : count + (count === 1 ? " day left" : " days left")
      color: Commons.Color.popups.text
    }
  }

  Item {
    width: parent.width
    height: root.grid.height
    Accessible.role: Accessible.Graphic
    Accessible.name: "Day " + root.day + " of " + root.days

    Repeater {
      model: root.days

      Rectangle {
        required property int index
        readonly property bool today: index === root.day - 1

        x: index % root.grid.columns * root.grid.pitch
        y: Math.floor(index / root.grid.columns) * root.grid.pitch
        width: root.grid.pitch * 0.6
        height: width
        radius: width / 2
        scale: today ? 1.4 : 1
        color: today ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, index < root.day ? 0.75 : 0.2)
      }
    }
  }
}
