import QtQuick
import qs.Commons
import qs.Ui

// Previous, play or pause, next.
Row {
  id: controls

  required property var media
  required property color ink
  required property color fill
  property real playSize: Style.space(32)
  readonly property var player: media.player

  spacing: Style.space(6)

  PanelActionButton {
    anchors.verticalCenter: parent.verticalCenter
    iconText: "󰒮"
    foreground: controls.ink
    enabled: controls.player?.canGoPrevious ?? false
    Accessible.role: Accessible.Button
    Accessible.name: "Previous"
    Accessible.onPressAction: clicked()
    onClicked: controls.player.previous()
  }

  PanelActionButton {
    property bool hot: false

    size: controls.playSize | 1
    radius: size / 2
    color: Util.alpha(controls.fill, !enabled ? 0.4 : hot ? 0.85 : 1)
    iconText: controls.media.playing ? "󰏤" : "󰐊"
    foreground: Util.luminance(controls.fill) > 0.18 ? "black" : "white"
    enabled: controls.player?.canTogglePlaying ?? true // without a player it opens Spotify
    Accessible.role: Accessible.Button
    Accessible.name: !controls.player ? "Open Spotify" : controls.media.playing ? "Pause" : "Play"
    Accessible.onPressAction: clicked()
    onHovered: isHovered => hot = isHovered
    onClicked: controls.player ? controls.player.togglePlaying() : controls.media.toggleApp()
  }

  PanelActionButton {
    anchors.verticalCenter: parent.verticalCenter
    iconText: "󰒭"
    foreground: controls.ink
    enabled: controls.player?.canGoNext ?? false
    Accessible.role: Accessible.Button
    Accessible.name: "Next"
    Accessible.onPressAction: clicked()
    onClicked: controls.player.next()
  }
}
