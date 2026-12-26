import QtQuick
import qs.Commons

// How far the track is. A click jumps there.
// Not a PanelSlider: that keeps right-clicks, which belong to the host, and animates every tick.
Item {
  id: bar

  required property var media
  required property color ink
  required property color fill

  implicitHeight: Style.space(12) // taller than what is drawn, to be easy to click
  enabled: (media.player?.canSeek ?? false) && media.length > 0

  Accessible.role: Accessible.ProgressBar
  Accessible.name: "Position " + media.formatTime(media.position) + " of " + media.formatTime(media.length)

  HoverHandler { cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: point => bar.media.player.position = point.position.x / bar.width * bar.media.length }

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: Style.space(4)
    radius: height / 2
    color: Util.alpha(bar.ink, 0.2)

    Rectangle {
      width: parent.width * bar.media.progress
      height: parent.height
      radius: parent.radius
      color: bar.fill
    }
  }
}
