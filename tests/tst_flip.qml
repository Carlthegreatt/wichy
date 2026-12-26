// Run: QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tst_flip.qml
import QtQuick
import QtTest
import "../widgets/flip-clock"

TestCase {
  name: "FlipClock"
  when: windowShown; visible: true
  width: 1536; height: 864

  QtObject {
    id: prefs
    property bool use24Hour: false
    property bool showSeconds: false
    property bool showPeriod: true
    property int screenPercent: 78
    property int cardTransparency: 0
    property string font: "Adwaita Sans"
    property var colors: ({ background: "#000000", card: "#111111", digits: "#b8b8b8" })
  }

  FlipClock { id: clock; settings: prefs; width: 1536; height: 864 }

  function init() {
    prefs.use24Hour = prefs.showSeconds = false
    prefs.showPeriod = true
    prefs.screenPercent = 78
    prefs.cardTransparency = 0
    prefs.font = "Adwaita Sans"
  }

  function cards() { return clock.children[0].children }

  function test_time_data() {
    return [
      { tag: "midnight", h: 0, m: 0, hour: "12", minute: "00", label: "AM" },
      { tag: "noon", h: 12, m: 5, hour: "12", minute: "05", label: "PM" },
      { tag: "evening", h: 22, m: 59, hour: "10", minute: "59", label: "PM" }
    ]
  }
  function test_time(d) {
    clock.time = new Date(2026, 0, 1, d.h, d.m)
    compare(cards()[0].value, d.hour)
    compare(cards()[0].label, d.label)
    compare(cards()[1].value, d.minute)
    tryCompare(cards()[1], "shown", d.minute, 2000)
  }

  function test_rollover() {
    prefs.showSeconds = true
    clock.time = new Date(2026, 0, 1, 11, 59, 59)
    clock.time = new Date(2026, 0, 1, 12, 0, 0)
    compare([0, 1, 2].map(i => cards()[i].value), ["12", "00", "00"])
    compare(cards()[0].label, "PM")
    prefs.use24Hour = true
    clock.time = new Date(2026, 0, 2, 0, 0, 0)
    compare(cards()[0].value, "00")
  }

  function test_transparency_data() {
    return [
      { tag: "solid", percent: 0, card: "#111111" },
      { tag: "half", percent: 50, card: "#080808" },
      { tag: "gone", percent: 100, card: "#000000" },
      { tag: "out of range", percent: 900, card: "#000000" }
    ]
  }
  function test_transparency(d) {
    prefs.cardTransparency = d.percent
    fuzzyCompare(clock.colors.card, d.card, 1)
  }

  function test_size_data() {
    return [
      { tag: "half", percent: 50, seconds: false, width: 0.5 },
      { tag: "half with seconds", percent: 50, seconds: true, width: 0.5 },
      { tag: "edge to edge", percent: 100, seconds: false, width: 1 },
      { tag: "out of range", percent: 900, seconds: false, width: 1 }
    ]
  }
  function test_size(d) {
    prefs.screenPercent = d.percent
    prefs.showSeconds = d.seconds
    tryVerify(() => Math.abs(clock.children[0].width / clock.width - d.width) < 0.001)
    verify(cards()[0].height < clock.height)
  }
  function test_size_wide_screen() {
    prefs.screenPercent = 100
    clock.height = 300 // too low for cards this wide
    verify(cards()[0].height < 300)
    clock.height = 864
  }

  function test_font_fits_data() {
    return ["Adwaita Sans", "League Gothic", "Liberation Serif", "JetBrainsMono Nerd Font", "No Such Font"].map(f => ({ tag: f }))
  }
  function test_font_fits(d) {
    prefs.font = d.tag
    clock.time = new Date(2026, 0, 1, 7, 0)
    var minutes = cards()[1]
    tryCompare(minutes, "shown", "00", 2000)
    var image = grabImage(clock)
    var size = minutes.width
    var at = minutes.mapToItem(clock, 0, 0)
    var pixel = (x, y) => image.pixel(at.x + size * x, at.y + size * y)
    var blank = pixel(0.5, 0.04)
    for (var i = 0.1; i < 0.45; i += 0.02) {
      for (var edge of [0.03, 0.97]) {
        compare(pixel(edge, i), blank)
        compare(pixel(i, edge), blank)
      }
    }
    var first = 0.01, last = 0.99
    while (Qt.colorEqual(pixel(first, 0.4), blank)) first += 0.002
    while (Qt.colorEqual(pixel(last, 0.4), blank)) last -= 0.002
    fuzzyCompare(first, 1 - last, 0.01) // centred, and neither side cut off
    fuzzyCompare(first, 0.075, 0.015)
    verify(!Qt.colorEqual(pixel(0.28, 0.125), blank)) // top of the first zero
  }

  // Two see-through layers on top of each other would be brighter than one.
  function test_see_through_cards() {
    var card = Qt.createComponent("../widgets/flip-clock/FlipCard.qml").createObject(clock, { width: 200, fontFamily: "Adwaita Sans", value: "01",
      colors: { background: "#000000", card: "#80ffffff", digits: "#ff0000" } })
    tryCompare(card, "shown", "01", 2000)
    for (var angle of [0.5, 60, 120, 179.5, 180]) {
      card.angle = angle
      var image = grabImage(card)
      var flapIsUpper = angle < 90
      fuzzyCompare(image.pixel(8, flapIsUpper ? 180 : 20), "#808080", 2) // the half without the flap
      if (angle < 1 || angle > 179) fuzzyCompare(image.pixel(8, flapIsUpper ? 20 : 180), "#808080", 2) // under the flap
    }
    card.hingeGap = 6
    card.colors = { background: "transparent", card: "#80ffffff", digits: "#ff0000" }
    for (angle of [0.5, 180]) {
      card.angle = angle
      image = grabImage(card)
      compare(image.pixel(8, 100), "#000000") // the gap shows what is behind the card
      fuzzyCompare(image.pixel(8, 94), "#808080", 2)
      fuzzyCompare(image.pixel(8, 105), "#808080", 2)
    }
    card.destroy()
  }

  function test_preferences() {
    clock.time = new Date(2026, 0, 1, 7, 5, 9)
    prefs.showPeriod = false
    compare(cards()[0].label, "")
    prefs.showPeriod = true
    prefs.use24Hour = true
    compare(cards()[0].value, "07")
    compare(cards()[0].label, "")
    verify(!cards()[2].visible)
    prefs.showSeconds = true
    verify(cards()[2].visible)
    compare(cards()[2].value, "09")
    tryVerify(() => clock.children[0].width > 2 * cards()[0].width && clock.children[0].width < clock.width) // laid out on the next frame
    prefs.showSeconds = false
  }
}
