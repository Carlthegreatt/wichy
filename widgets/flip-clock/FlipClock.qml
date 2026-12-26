import QtQuick

Rectangle {
  id: clock

  required property var settings
  property date time
  property real digitScale: 1
  property real digitGap: 0.08
  property real cardRadius: cardSize * 0.05
  property real hingeGap: 0
  readonly property int cards: settings.showSeconds ? 3 : 2
  readonly property real gap: 0.04 // of a card
  readonly property real cardSize: Math.min(width * Math.max(10, Math.min(100, settings.screenPercent)) / 100 / (cards + (cards - 1) * gap), height * 0.96)

  // Blended rather than see-through, so the digits behind a moving flap stay hidden.
  property var colors: ({
    background: settings.colors.background,
    digits: settings.colors.digits,
    card: Qt.tint(settings.colors.background, Qt.alpha(settings.colors.card, 1 - Math.max(0, Math.min(100, settings.cardTransparency)) / 100))
  })

  function pad(n) { return String(n).padStart(2, "0") }

  color: settings.colors.background

  component Card: FlipCard {
    width: clock.cardSize
    colors: clock.colors
    fontFamily: clock.settings.font
    digitScale: clock.digitScale
    digitGap: clock.digitGap
    radius: clock.cardRadius
    hingeGap: clock.hingeGap
  }

  Row {
    anchors.centerIn: parent
    spacing: clock.cardSize * clock.gap

    Card {
      value: clock.settings.use24Hour ? clock.pad(clock.time.getHours()) : clock.time.getHours() % 12 || 12
      label: clock.settings.use24Hour || !clock.settings.showPeriod ? "" : clock.time.getHours() < 12 ? "AM" : "PM"
    }
    Card {
      value: clock.pad(clock.time.getMinutes())
    }
    Card {
      visible: clock.settings.showSeconds
      value: clock.pad(clock.time.getSeconds())
    }
  }
}
