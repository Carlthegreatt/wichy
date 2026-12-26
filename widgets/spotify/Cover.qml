import QtQuick
import Quickshell.Widgets
import qs.Commons

// A large cover in the middle, over its own blur.
// A browser only hands out a 150 pixel cover, so it is not drawn much larger than that.
ClippingRectangle {
  id: card

  required property var media
  readonly property bool narrow: width < Style.space(220)

  implicitHeight: content.height + 2 * content.y
  radius: Style.cornerRadius
  color: Qt.rgba(0, 0, 0, 0.6)

  Backdrop { anchors.fill: parent; media: card.media }

  Column {
    id: content
    x: Style.space(card.narrow ? 12 : 16)
    y: x
    width: parent.width - 2 * x
    spacing: Style.space(card.narrow ? 8 : 12)

    Art {
      media: card.media
      anchors.horizontalCenter: parent.horizontalCenter
      width: Math.min(parent.width, Style.space(168))
    }

    TrackText { width: parent.width; media: card.media; ink: "white"; alignment: Text.AlignHCenter; titleSize: card.narrow ? Style.font.body : Style.font.title }
    SeekBar { width: parent.width; media: card.media; ink: "white"; fill: "white" }
    Controls { anchors.horizontalCenter: parent.horizontalCenter; media: card.media; ink: "white"; fill: "white"; playSize: Style.space(card.narrow ? 28 : 32) }
  }
}
