import QtQuick

// One split-flap card. Changing `value` drops the top flap onto the new value.
Item {
  id: card

  required property var colors // background, card, digits
  required property string fontFamily
  property string value
  property string label
  property string shown // what the card showed before the flip in progress
  property real angle: 180
  property real digitScale: 1 // smaller leaves more room around the digits
  property real digitGap: 0.08 // between the digits, of a zero's width
  property real radius: width * 0.05
  property real hingeGap: 0 // see-through gap between the halves, in pixels

  // How much of the half behind it the moving flap hides. That part is not drawn, so see-through cards work.
  readonly property real covered: height / 2 * Math.abs(Math.cos(angle * Math.PI / 180)) / (1 - Math.sin(angle * Math.PI / 180) / 26)

  // Digits get the same height, width and gap in every font, like the printed ones on a real flap.
  readonly property rect ink: metrics.tightBoundingRect
  readonly property real digitSize: height * 0.776 * digitScale / ink.height * metrics.font.pixelSize
  readonly property real inkScale: digitSize / metrics.font.pixelSize
  readonly property real gap: zero.tightBoundingRect.width * digitGap
  readonly property real spacing: (gap - (ink.width - 2 * zero.tightBoundingRect.width)) * inkScale
  readonly property real stretch: width * 0.86 * digitScale / (ink.width * inkScale + spacing)

  height: width
  onValueChanged: flip.restart()

  TextMetrics { id: zero; text: "0"; font: metrics.font }
  TextMetrics { id: metrics; text: "00"; font { family: card.fontFamily; weight: Font.Bold; pixelSize: 100 } }

  component Half: Item {
    id: half
    property bool upper
    property string text
    property real shade: 0
    property real covered: 0
    readonly property real inset: Math.max(covered, card.hingeGap / 2)

    y: upper ? 0 : card.height / 2 + inset
    width: card.width
    height: card.height / 2 - inset
    clip: true

    Rectangle {
      y: -half.y
      width: card.width
      height: card.height
      radius: card.radius
      color: card.colors.card

      Text {
        id: digits
        anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: card.spacing / 2 * card.stretch } // the last digit carries spacing too
        leftPadding: card.digitSize * 0.2 // the layer cuts at the text box, which tight spacing makes narrower than the ink
        rightPadding: leftPadding
        y: card.height / 2 - baselineOffset - (card.ink.y + card.ink.height / 2) * card.inkScale
        text: half.text
        textFormat: Text.PlainText
        color: card.colors.digits
        font { family: card.fontFamily; weight: Font.Bold; pixelSize: card.digitSize; letterSpacing: card.spacing }
        transform: Scale { origin.x: digits.width / 2; xScale: card.stretch }
        renderType: Text.NativeRendering // the other renderers leave seams or facets at this size
        layer { enabled: true; smooth: true }
      }
    }
    Rectangle { y: -half.y; width: card.width; height: card.height; radius: card.radius; color: "black"; opacity: half.shade }
  }

  Half { upper: true; text: card.value; covered: card.angle < 90 ? card.covered : 0 }
  Half { upper: false; text: card.shown; covered: card.angle >= 90 ? card.covered : 0 }
  Half {
    upper: true
    text: card.shown
    visible: card.angle < 90
    shade: card.angle / 150
    transform: Rotation { distanceToPlane: card.height * 13; origin.x: card.width / 2; origin.y: card.height / 2; axis { x: 1; y: 0; z: 0 } angle: -card.angle }
  }
  Half {
    upper: false
    text: card.value
    visible: card.angle >= 90
    shade: (180 - card.angle) / 150
    transform: Rotation { distanceToPlane: card.height * 13; origin.x: card.width / 2; origin.y: -card.hingeGap / 2; axis { x: 1; y: 0; z: 0 } angle: 180 - card.angle }
  }

  Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: Math.max(1, card.height * 0.006); color: card.colors.background }

  Text {
    x: card.width * 0.05
    y: card.height * 0.09
    text: card.label
    textFormat: Text.PlainText
    color: card.colors.digits
    font { family: card.fontFamily; weight: Font.Bold; pixelSize: card.height * 0.075 }
    transform: Scale { xScale: card.stretch }
  }

  SequentialAnimation {
    id: flip
    NumberAnimation { target: card; property: "angle"; from: 0; to: 180; duration: 700; easing.type: Easing.InOutQuad }
    ScriptAction { script: card.shown = card.value }
  }
}
