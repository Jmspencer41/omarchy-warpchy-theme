import QtQuick
import QtQuick.Window
// A bare window showing the warp field with the JSON config given as the last command-line argument.
// Used by tools/render-backgrounds.sh to render stills with the same shader the desktop runs.
Window {
  visible: true; width: 1280; height: 720; color: "black"
  property var cfgs: JSON.parse(Qt.application.arguments[Qt.application.arguments.length - 1] || "{}")
  Loader { anchors.fill: parent; source: Qt.resolvedUrl("../engine/WarpField.qml")
    onLoaded: { item.cfg = cfgs; item.warp = cfgs.w !== undefined ? cfgs.w : 0.9 } }
}
