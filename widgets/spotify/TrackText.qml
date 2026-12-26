import QtQuick
import qs.Commons

// Title over artist. A click shows or hides Spotify.
Column {
  id: track

  required property var media
  required property color ink
  property int alignment: Text.AlignLeft
  property real titleSize: Style.font.title

  spacing: Style.space(2)

  Accessible.role: Accessible.Button
  Accessible.name: "Show or hide Spotify"
  Accessible.onPressAction: media.toggleApp()

  HoverHandler { cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: track.media.toggleApp() }

  Text {
    width: parent.width
    text: track.media.title
    textFormat: Text.PlainText
    elide: Text.ElideRight
    horizontalAlignment: track.alignment
    color: track.ink
    font.family: Style.font.family
    font.pixelSize: track.titleSize
    font.bold: true
  }

  Text {
    width: parent.width
    text: track.media.artist
    textFormat: Text.PlainText
    elide: Text.ElideRight
    horizontalAlignment: track.alignment
    color: Util.alpha(track.ink, 0.75)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }
}
