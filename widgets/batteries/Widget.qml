import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons

// A ring for each battery: the laptop's, and those of paired and connected devices.
Item {
  id: root

  property real fixedHeight: 0 // set by the host once the user picks a height
  readonly property bool ready: UPower.displayDevice?.ready ?? false
  readonly property var batteries: store.batteries.filter(battery => !store.values.hidden.includes(battery.key))

  implicitHeight: Math.max(fixedHeight, rings.implicitHeight, message.implicitHeight)

  Grid {
    id: rings
    readonly property real cell: (width - (columns - 1) * spacing) / columns
    readonly property int rows: Math.ceil(root.batteries.length / columns)
    readonly property real label: store.values.showPercentage ? metrics.height + Style.space(4) : 0
    // Follows a height the user picks, down to where the icon can still be read.
    readonly property real ring: Math.min(cell, root.fixedHeight > 0
      ? Math.max(Style.space(28), (root.fixedHeight - (rows - 1) * spacing) / rows - label) : Style.space(44))

    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    spacing: Style.space(8)
    columns: Math.max(1, Math.min(root.batteries.length, Math.floor((width + spacing) / (Style.space(44) + spacing))))

    Repeater {
      model: root.batteries

      Column {
        id: battery
        required property var modelData
        readonly property bool known: modelData.percent >= 0
        readonly property bool low: known && modelData.percent <= 20 && !modelData.charging

        width: rings.cell
        spacing: Style.space(4)
        Accessible.role: Accessible.StaticText
        Accessible.name: modelData.name + ", " + (!modelData.connected ? "not connected" : !known ? "charge not known" : modelData.percent + "%" + (modelData.charging ? ", charging" : ""))

        Shape {
          id: ring
          readonly property real stroke: width / 9

          anchors.horizontalCenter: parent.horizontalCenter
          width: rings.ring
          height: width
          preferredRendererType: Shape.CurveRenderer

          ShapePath {
            strokeColor: Util.alpha(Commons.Color.popups.text, 0.15)
            strokeWidth: ring.stroke
            fillColor: "transparent"
            PathAngleArc {
              centerX: ring.width / 2
              centerY: centerX
              radiusX: (ring.width - ring.stroke) / 2
              radiusY: radiusX
              sweepAngle: 360
            }
          }
          ShapePath {
            strokeColor: battery.low ? Commons.Color.urgent : Commons.Color.accent
            strokeWidth: ring.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
              centerX: ring.width / 2
              centerY: centerX
              radiusX: (ring.width - ring.stroke) / 2
              radiusY: radiusX
              startAngle: -90
              sweepAngle: 3.6 * Math.max(0, battery.modelData.percent)
            }
          }

          Text {
            anchors.centerIn: parent
            text: battery.modelData.icon
            color: Util.alpha(Commons.Color.popups.text, battery.modelData.connected ? 0.7 : 0.35)
            font.family: Style.font.family
            font.pixelSize: ring.width * 0.4
          }
        }

        Text {
          visible: store.values.showPercentage
          anchors.horizontalCenter: parent.horizontalCenter
          text: battery.known ? (battery.modelData.charging ? "󱐋" : "") + battery.modelData.percent + "%" : "–"
          color: battery.low ? Commons.Color.urgent : Util.alpha(Commons.Color.popups.text, battery.known ? 1 : 0.5)
          font: metrics.font
        }
      }
    }
  }

  Text {
    id: message
    visible: root.batteries.length === 0
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    text: store.batteries.length ? "All devices are hidden: right-click, then the gear" : root.ready ? "No batteries" : wait.running ? "…" : "Can't read the batteries"
    wrapMode: Text.Wrap
    color: store.batteries.length || root.ready || wait.running ? Util.alpha(Commons.Color.popups.text, 0.7) : Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  FontMetrics {
    id: metrics
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Batteries { id: store }

  // UPower reports no error when it is not there, so silence is the only sign.
  Timer { id: wait; interval: 5000; running: true }
}
