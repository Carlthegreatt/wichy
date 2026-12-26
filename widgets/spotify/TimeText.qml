import QtQuick
import qs.Commons

Text {
  required property color ink

  color: Util.alpha(ink, 0.75)
  font.family: Style.font.family
  font.pixelSize: Style.font.caption
}
