import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One on/off setting.
RowLayout {
    id: root
    property string label
    property string hint
    property string key
    property bool fallback: true
    readonly property bool current: backend.settings[key] !== undefined ? backend.settings[key] : fallback

    spacing: 16
    Layout.fillWidth: true

    ColumnLayout {
        spacing: 2
        Label { text: root.label }
        Label { visible: root.hint !== ""; text: root.hint; color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
    }
    Item { Layout.fillWidth: true }
    Switch {
        objectName: "switch-" + root.key
        checked: root.current
        Material.roundedScale: theme.radius
        onToggled: backend.setValue(root.key, checked)
    }
}
