import QtQuick
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// The album cover, or Spotify's logo without one. A click shows or hides Spotify.
ClippingRectangle {
  id: art

  required property var media

  height: width
  radius: Style.cornerRadius
  color: Util.mix(Commons.Color.background, Commons.Color.foreground, 0.15)

  Text {
    anchors.centerIn: parent
    text: "󰓇"
    color: Util.alpha(Commons.Color.foreground, 0.7)
    font.family: Style.font.family
    font.pixelSize: Math.max(1, Math.round(art.width * 0.45))
  }

  Image {
    anchors.fill: parent
    source: art.media.artUrl
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    mipmap: true
  }

  HoverHandler { cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: art.media.toggleApp() }
}
