import QtQuick
import "Pomodoro.js" as Pomodoro

// Four digits and a colon in tty-clock's shapes and columns, centered in the parent.
Item {
  id: root

  required property var digits
  required property int cell // half a block, in whole pixels so the blocks stay even
  required property color ink

  x: Math.round((parent.width - width) / 2)
  y: Math.round((parent.height - height) / 2)
  width: 32 * cell
  height: 10 * cell

  Repeater {
    model: 4

    Item {
      id: digit
      required property int index
      x: [0, 7, 19, 26][index] * root.cell

      Repeater {
        model: 15

        Rectangle {
          required property int index
          visible: Pomodoro.GLYPHS[root.digits[digit.index]][index] === "#"
          x: index % 3 * width
          y: Math.floor(index / 3) * height
          width: 2 * root.cell
          height: width
          color: root.ink
        }
      }
    }
  }

  Repeater {
    model: 2

    Rectangle {
      required property int index
      x: 15 * root.cell
      y: (1 + 2 * index) * height
      width: 2 * root.cell
      height: width
      color: root.ink
    }
  }
}
