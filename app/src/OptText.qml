import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One text setting. It is written when the field is accepted or loses focus.
ColumnLayout {
    id: root
    property string label
    property string key
    property string placeholder
    property bool upper: false
    readonly property string current: backend.settings[key] !== undefined ? String(backend.settings[key]) : ""

    spacing: 6
    Layout.fillWidth: true

    TextField {
        id: field
        objectName: "text-" + root.key
        Layout.fillWidth: true
        placeholderText: root.label
        text: root.current
        Material.roundedScale: theme.radius
        function commit() {
            const v = root.upper ? text.toUpperCase() : text
            if (v === "") backend.unsetValue(root.key); else backend.setValue(root.key, v)
        }
        onAccepted: { commit(); focus = false }
        onEditingFinished: commit()
    }
    Label { visible: root.placeholder !== ""; text: root.placeholder; color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
}
