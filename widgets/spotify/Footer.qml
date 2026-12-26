import QtQuick
import qs.Commons
import qs.Commons as Commons

// The track and controls under a drawing, in the theme's colors.
Column {
  id: footer

  required property var media
  readonly property color ink: Commons.Color.popups.text
  readonly property bool narrow: width < Style.space(230)

  spacing: Style.space(8)

  Grid {
    width: parent.width
    columns: footer.narrow ? 1 : 2
    spacing: Style.space(8)
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: footer.narrow ? Grid.AlignHCenter : Grid.AlignLeft

    TrackText {
      width: footer.narrow ? footer.width : footer.width - controls.width - parent.spacing
      media: footer.media
      ink: footer.ink
      titleSize: footer.narrow ? Style.font.body : Style.font.title
    }

    Controls { id: controls; media: footer.media; ink: footer.ink; fill: Commons.Color.accent }
  }

  SeekBar { width: parent.width; media: footer.media; ink: footer.ink; fill: Commons.Color.accent }
}
