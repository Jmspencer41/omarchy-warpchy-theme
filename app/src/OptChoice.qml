import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One setting picked from a few named values, as a row of buttons.
ColumnLayout {
    id: root
    property string label
    property string key
    property var fallback
    property var options: []   // [{ text, value }]
    readonly property var current: backend.settings[key] !== undefined ? backend.settings[key] : fallback

    spacing: 6
    Layout.fillWidth: true

    Label { text: root.label }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: root.options
            delegate: Button {
                id: btn
                required property var modelData
                objectName: "choice-" + root.key + "-" + modelData.value
                text: modelData.text
                checkable: true
                checked: String(root.current) === String(modelData.value)
                flat: !checked
                highlighted: checked
                focusPolicy: Qt.NoFocus
                Material.roundedScale: theme.radius
                onClicked: backend.setValue(root.key, modelData.value)
                contentItem: Label {
                    text: btn.text
                    font: btn.font
                    color: btn.checked ? theme.accentForeground : theme.foreground
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }
}
