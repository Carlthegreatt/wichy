import QtQuick
import qs.Commons

// The bar between the elapsed time and the length.
Item {
  id: seek

  required property var media
  required property color ink
  required property color fill

  implicitHeight: elapsed.implicitHeight

  TimeText { id: elapsed; text: seek.media.formatTime(seek.media.position); ink: seek.ink }

  Bar {
    anchors { left: elapsed.right; right: total.left; leftMargin: Style.space(8); rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
    media: seek.media
    ink: seek.ink
    fill: seek.fill
  }

  TimeText { id: total; anchors.right: parent.right; text: seek.media.formatTime(seek.media.length); ink: seek.ink }
}
