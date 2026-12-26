import QtQuick
import QtQuick.Effects
import qs.Commons

// The album cover, blurred and darkened enough for white text on any cover.
Item {
  id: backdrop

  required property var media

  Image {
    id: image
    anchors.fill: parent
    anchors.margins: -Style.space(32) // the blur fades out at its edges
    source: backdrop.media.artUrl
    sourceSize: Qt.size(64, 64)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    visible: false
  }

  MultiEffect {
    anchors.fill: image
    source: image
    autoPaddingEnabled: false
    blurEnabled: true
    blur: 1
    blurMax: 64
    saturation: 0.3
  }

  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.6) }
      GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.72) }
    }
  }
}
