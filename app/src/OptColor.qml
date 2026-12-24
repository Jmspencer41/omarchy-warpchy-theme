import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One color setting: a swatch and a hex field. It is written when the field is accepted or loses
// focus, and only when it is a valid six-digit hex color.
RowLayout {
    id: root
    property string label
    property string key
    property string fallback: "ffffff"
    readonly property string current: backend.settings[key] !== undefined ? String(backend.settings[key]).replace("#", "") : fallback

    spacing: 16
    Layout.fillWidth: true

    Label { text: root.label; Layout.preferredWidth: 180; elide: Text.ElideRight }
    Rectangle {
        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 6
        color: "#" + root.current; border.color: theme.colors.selection
    }
    TextField {
        id: field
        objectName: "color-" + root.key
        Layout.preferredWidth: 120
        text: root.current
        maximumLength: 7
        Material.roundedScale: theme.radius
        readonly property bool valid: /^#?[0-9a-fA-F]{6}$/.test(text)
        function commit() { if (valid) backend.setValue(root.key, text.replace("#", "").toLowerCase()); else text = root.current }
        onAccepted: { commit(); focus = false }
        onEditingFinished: commit()
    }
    Item { Layout.fillWidth: true }
}
