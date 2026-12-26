import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// A record in its sleeve. It slides out while music plays.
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

    Item {
      id: set
      readonly property real out: 0.5 // how much of the record shows while playing
      anchors.horizontalCenter: parent.horizontalCenter
      width: sleeve.width * (1 + out)
      height: sleeve.height

      ClippingRectangle {
        id: record
        x: sleeve.width * (card.media.playing ? 1 + set.out : 1.15) - width
        anchors.verticalCenter: parent.verticalCenter
        width: sleeve.width * 0.96
        height: width
        radius: width / 2
        color: "transparent"

        // Light catching the grooves, as four soft streaks.
        Shape {
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer

          ShapePath {
            strokeColor: "transparent"
            fillGradient: ConicalGradient {
              centerX: record.width / 2
              centerY: record.height / 2
              angle: 20
              GradientStop { position: 0; color: "#4a4a4a" }
              GradientStop { position: 0.12; color: "#141414" }
              GradientStop { position: 0.38; color: "#141414" }
              GradientStop { position: 0.5; color: "#4a4a4a" }
              GradientStop { position: 0.62; color: "#141414" }
              GradientStop { position: 0.88; color: "#141414" }
              GradientStop { position: 1; color: "#4a4a4a" }
            }
            PathAngleArc {
              centerX: record.width / 2
              centerY: record.height / 2
              radiusX: record.width / 2
              radiusY: radiusX
              sweepAngle: 360
            }
          }
        }

        Repeater {
          model: 9

          Rectangle {
            required property int index
            anchors.centerIn: parent
            width: record.width * (0.95 - index * 0.06)
            height: width
            radius: width / 2
            color: "transparent"
            border.color: Qt.rgba(0, 0, 0, 0.45)
          }
        }

        Art {
          anchors.centerIn: parent
          media: card.media
          width: record.width * 0.36
          radius: width / 2
        }

        Rectangle {
          anchors.centerIn: parent
          width: record.width * 0.04
          height: width
          radius: width / 2
          color: Commons.Color.background
        }

        // The sleeve's shadow.
        Rectangle {
          x: sleeve.width - record.x
          width: Style.space(12)
          height: parent.height
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.5) }
            GradientStop { position: 1; color: "transparent" }
          }
        }
      }

      Art {
        id: sleeve
        media: card.media
        width: Math.min(content.width / (1 + set.out), Style.space(168))
        radius: Math.min(Style.cornerRadius, Style.space(4))
      }
    }

    Footer { width: parent.width; media: card.media }
  }
}
