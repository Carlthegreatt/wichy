import QtQuick
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// A cassette with the cover as its label. The tape winds from the left reel to the right one as the track plays.
Rectangle {
  id: card

  required property var media

  implicitHeight: content.height + 2 * content.y
  radius: Style.cornerRadius
  color: Util.alpha(Commons.Color.popups.background, 0.6)

  Column {
    id: content
    x: Style.space(12)
    y: x
    width: parent.width - 2 * x
    spacing: Style.space(12)

    Rectangle {
      id: shell
      readonly property real unit: width / 100
      readonly property color plastic: Util.mix(Commons.Color.background, Commons.Color.foreground, 0.12)
      readonly property color edge: Util.mix(Commons.Color.background, Commons.Color.foreground, 0.3)

      anchors.horizontalCenter: parent.horizontalCenter
      width: Math.min(parent.width, Style.space(320))
      height: unit * 63
      radius: unit * 3
      color: plastic
      border.color: edge

      // Screws.
      Repeater {
        model: [[2.2, 2.2], [95.8, 2.2], [2.2, 58.8], [95.8, 58.8]]

        Rectangle {
          required property var modelData
          x: modelData[0] * shell.unit
          y: modelData[1] * shell.unit
          width: 2 * shell.unit
          height: width
          radius: width / 2
          color: shell.edge
        }
      }

      ClippingRectangle {
        id: label
        x: 6 * shell.unit
        y: 5 * shell.unit
        width: 88 * shell.unit
        height: 42 * shell.unit
        radius: 2 * shell.unit
        color: Commons.Color.accent

        Image {
          anchors.fill: parent
          source: card.media.artUrl
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          mipmap: true // as in Art, which shares the picture
        }

        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: card.media.toggleApp() }
      }

      // The window onto the tape.
      ClippingRectangle {
        id: tapeWindow
        anchors.horizontalCenter: parent.horizontalCenter
        y: 16 * shell.unit
        width: 58 * shell.unit
        height: 20 * shell.unit
        radius: height / 2
        color: "#1b1b1b"
        border.color: shell.edge
        border.width: Math.max(1, shell.unit * 0.8)

        Repeater {
          model: [1 - card.media.progress, card.media.progress] // how full each reel is

          Item {
            id: reel
            required property int index
            required property real modelData
            // The tape on a reel covers an area, so its radius grows with the square root.
            readonly property real tapeRadius: shell.unit * Math.sqrt(49 + modelData * (289 - 49))

            x: tapeWindow.width / 2 + (index ? 1 : -1) * 18.5 * shell.unit - tapeWindow.border.width
            y: tapeWindow.height / 2 - tapeWindow.border.width

            Rectangle {
              anchors.centerIn: parent
              width: 2 * reel.tapeRadius
              height: width
              radius: width / 2
              color: "#4b382c"
              border.color: "#6a5140"
            }

            Rectangle {
              anchors.centerIn: parent
              width: 13 * shell.unit
              height: width
              radius: width / 2
              color: "#e8e6e1"
            }

            Rectangle {
              anchors.centerIn: parent
              width: 8 * shell.unit
              height: width
              radius: width / 2
              color: "#1b1b1b"
            }

            Repeater {
              model: 6

              Rectangle {
                required property int index
                x: -width / 2
                y: -4.2 * shell.unit
                width: 1.3 * shell.unit
                height: 1.9 * shell.unit
                color: "#e8e6e1"
                transform: Rotation { origin.x: width / 2; origin.y: 4.2 * shell.unit; angle: index * 60 }
              }
            }
          }
        }
      }

      // The raised part around the tape head, with its holes.
      Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        width: 64 * shell.unit
        height: 11 * shell.unit
        radius: shell.unit
        color: Util.mix(shell.plastic, Commons.Color.foreground, 0.06)
        border.color: shell.edge

        Row {
          anchors.centerIn: parent
          spacing: 9 * shell.unit

          Repeater {
            model: 4

            Rectangle {
              width: 3.4 * shell.unit
              height: width
              radius: width / 2
              color: Commons.Color.background
            }
          }
        }
      }
    }

    Footer { width: parent.width; media: card.media }
  }
}
