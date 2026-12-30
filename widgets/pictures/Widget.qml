import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// The user's pictures, one at a time. Another one comes every ten minutes, or with a click.
ClippingRectangle {
  id: root

  property real fixedHeight: 0
  property int index: 0
  property real changedAt: Date.now()
  readonly property var pictures: settings.pictures
  readonly property string path: pictures[index] ?? ""
  readonly property bool shown: QsWindow.window?.visible ?? false
  readonly property bool failed: picture.status === Image.Error

  function next() {
    index = (index + 1) % pictures.length
    changedAt = Date.now()
  }

  function press() {
    if (pictures.length > 1) next()
    else if (!path) Quickshell.execDetached(["bash", decodeURIComponent(Qt.resolvedUrl("choose.sh").toString().replace("file://", ""))])
  }

  onPicturesChanged: {
    index = 0
    changedAt = Date.now()
  }

  implicitHeight: fixedHeight || Math.min(width, Style.space(400))
  radius: Style.cornerRadius
  color: Util.alpha(Commons.Color.popups.background, 0.6)

  Accessible.role: pictures.length === 1 ? Accessible.Graphic : Accessible.Button
  Accessible.name: message.visible ? message.text : pictures.length > 1 ? "Next picture" : "Picture"
  Accessible.onPressAction: press()

  // Not SizedImage, which shows phone photos on their side.
  Image {
    id: picture
    anchors.fill: parent
    visible: !root.failed
    source: Util.fileUrl(root.path)
    sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
    fillMode: Image.PreserveAspectCrop
    autoTransform: true
    asynchronous: true
    retainWhileLoading: true
    cache: false
  }

  Text {
    id: message
    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: Style.space(12) }
    visible: !root.path || root.failed
    text: root.failed ? "Can't open " + root.path.split("/").pop() : "Click to choose pictures"
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.Wrap
    maximumLineCount: 4
    elide: Text.ElideRight
    color: root.failed ? Commons.Color.urgent : Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  HoverHandler { cursorShape: root.pictures.length === 1 ? Qt.ArrowCursor : Qt.PointingHandCursor }
  TapHandler { onTapped: root.press() }

  // Looks at the clock, since hiding the widget starts the timer over.
  Timer {
    interval: 60000
    repeat: true
    triggeredOnStart: true
    running: root.shown && root.pictures.length > 1
    onTriggered: if (Date.now() - root.changedAt >= 600000) root.next()
  }

  FileView {
    path: Quickshell.env("WICHY_STORE") + "/pictures/settings.json"
    watchChanges: true
    printErrors: false // absent until pictures are chosen
    onFileChanged: reload()

    JsonAdapter { id: settings; property var pictures: [] }
  }
}
