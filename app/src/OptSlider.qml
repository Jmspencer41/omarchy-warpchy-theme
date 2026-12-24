import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One numeric setting: a label, a slider and the current value. The value is
// read from the backend's settings, so a change made in the terminal moves it.
RowLayout {
    id: root
    property string label
    property string key
    property real from: 0
    property real to: 1
    property real step: 0.05
    property real fallback: 0
    readonly property real current: backend.settings[key] !== undefined ? backend.settings[key] : fallback

    spacing: 16
    Layout.fillWidth: true

    Label { text: root.label; Layout.preferredWidth: 180; elide: Text.ElideRight }
    Slider {
        id: slider
        objectName: "slider-" + root.key
        Layout.fillWidth: true
        from: root.from; to: root.to; stepSize: root.step
        value: root.current
        Material.roundedScale: theme.radius
        onMoved: backend.setValue(root.key, Math.round(value / root.step) * root.step)
    }
    Label {
        Layout.preferredWidth: 56
        horizontalAlignment: Text.AlignRight
        color: theme.colors.muted
        text: root.current.toLocaleString(Qt.locale(), 'f', root.step < 0.1 ? 2 : (root.step < 1 ? 1 : 0))
    }
}
