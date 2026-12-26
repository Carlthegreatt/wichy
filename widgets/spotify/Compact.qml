import QtQuick
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// Cover beside the track. Classic is in the theme's colors, Glass is over the blurred cover.
ClippingRectangle {
  id: card

  required property var media
  property bool glass: false
  readonly property color ink: glass ? "white" : Commons.Color.popups.text
  readonly property color fill: glass ? "white" : Commons.Color.accent
  readonly property real padding: Style.space(12)
  readonly property bool narrow: width < Style.space(240) // no room for the cover

  implicitHeight: (narrow ? stack.height : art.height) + 2 * padding
  radius: Style.cornerRadius
  color: Util.alpha(glass ? "black" : Commons.Color.popups.background, 0.6)

  Loader {
    active: card.glass
    anchors.fill: parent
    sourceComponent: Backdrop { media: card.media }
  }

  Art {
    id: art
    visible: !card.narrow
    x: card.padding
    y: card.padding
    width: Style.space(96)
    media: card.media
  }

  // Exactly as tall as the cover, with both its edges in use.
  Item {
    visible: !card.narrow
    anchors { left: art.right; right: parent.right; top: art.top; bottom: art.bottom }
    anchors { leftMargin: Style.space(14); rightMargin: card.padding }

    TrackText { width: parent.width; media: card.media; ink: card.ink }

    Bar {
      anchors { left: parent.left; right: parent.right; bottom: controls.top; bottomMargin: Style.space(4) }
      media: card.media
      ink: card.ink
      fill: card.fill
    }

    TimeText {
      anchors { left: parent.left; verticalCenter: controls.verticalCenter }
      text: card.media.formatTime(card.media.position)
      ink: card.ink
    }

    Controls {
      id: controls
      anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
      media: card.media
      ink: card.ink
      fill: card.fill
      playSize: Style.space(28)
      spacing: Style.space(4)
    }

    TimeText {
      anchors { right: parent.right; verticalCenter: controls.verticalCenter }
      text: card.media.formatTime(card.media.length)
      ink: card.ink
    }
  }

  Column {
    id: stack
    visible: card.narrow
    x: card.padding
    y: card.padding
    width: parent.width - 2 * x
    spacing: Style.space(8)

    TrackText { width: parent.width; media: card.media; ink: card.ink; titleSize: Style.font.body }
    SeekBar { width: parent.width; media: card.media; ink: card.ink; fill: card.fill }
    Controls { anchors.horizontalCenter: parent.horizontalCenter; media: card.media; ink: card.ink; fill: card.fill }
  }
}
