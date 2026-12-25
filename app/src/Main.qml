import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQuick.Effects

ApplicationWindow {
    id: win
    width: 980
    height: 700
    minimumWidth: 700
    minimumHeight: 480
    visible: true
    title: "Warpchy Helm"
    color: theme.background

    Material.theme: theme.light ? Material.Light : Material.Dark
    Material.accent: theme.accent
    Material.background: theme.background
    Material.foreground: theme.foreground

    readonly property bool rightToLeft: Qt.application.layoutDirection === Qt.RightToLeft
    // Bare keys must not fire while the user is typing in a field.
    readonly property bool typing: win.activeFocusItem !== null && win.activeFocusItem.hasOwnProperty("cursorPosition")
    property int section: 0

    readonly property var sections: [
        qsTr("Scene"), qsTr("Drive & colors"), qsTr("Look"), qsTr("Triggers"),
        qsTr("Reactions"), qsTr("Performance"), qsTr("Random & profiles"), qsTr("Engine")
    ]
    // What an event can fire. "off" means nothing happens.
    readonly property var effectOptions: [
        { text: qsTr("Nothing"), value: "off" }, { text: qsTr("Warp pulse"), value: "pulse" }, { text: qsTr("Flash"), value: "flash" },
        { text: qsTr("Jump"), value: "jump" }, { text: qsTr("Shake"), value: "shake" },
        { text: qsTr("Drop out"), value: "dropout" }, { text: qsTr("Red alert"), value: "alert" } ]

    Shortcut { sequence: "?"; enabled: !win.typing; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "F1"; onActivated: help.opened ? help.close() : help.open() }
    Shortcut { sequence: "Q"; enabled: !win.typing; onActivated: Qt.quit() }
    Shortcut { sequence: "Ctrl+Q"; onActivated: Qt.quit() }
    Shortcut { sequence: "Up"; enabled: !win.typing; onActivated: win.section = Math.max(0, win.section - 1) }
    Shortcut { sequence: "Down"; enabled: !win.typing; onActivated: win.section = Math.min(win.sections.length - 1, win.section + 1) }
    Shortcut { sequence: "1"; enabled: !win.typing; onActivated: win.section = 0 }
    Shortcut { sequence: "2"; enabled: !win.typing; onActivated: win.section = 1 }
    Shortcut { sequence: "3"; enabled: !win.typing; onActivated: win.section = 2 }
    Shortcut { sequence: "4"; enabled: !win.typing; onActivated: win.section = 3 }
    Shortcut { sequence: "5"; enabled: !win.typing; onActivated: win.section = 4 }
    Shortcut { sequence: "6"; enabled: !win.typing; onActivated: win.section = 5 }
    Shortcut { sequence: "7"; enabled: !win.typing; onActivated: win.section = 6 }
    Shortcut { sequence: "8"; enabled: !win.typing; onActivated: win.section = 7 }
    onClosing: backend.flush()

    // Plays an effect in the preview, and on the real wallpaper when the engine is running.
    function tryEffect(effect) { preview.fire(effect); backend.fireEffect(effect) }

    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: win.rightToLeft
        LayoutMirroring.childrenInherit: true

        RowLayout {
            anchors.fill: parent
            spacing: 0

            // Sidebar
            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 210
                color: Qt.darker(theme.background, 1.3)

                WarpField {
                    anchors.fill: parent
                    cfg: backend.settings
                    warp: 0.3
                    hudAllowed: false
                    dpr: Screen.devicePixelRatio
                    opacity: 0.4
                    running: win.active
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4

                    Label {
                        id: title
                        text: "WARPCHY"; font.bold: true; font.pixelSize: 18; font.letterSpacing: 4
                        color: theme.accent; Layout.bottomMargin: 14
                        // A slow glow, like a phosphor screen idling.
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true; shadowColor: theme.accent; shadowBlur: 1.0
                            shadowOpacity: titleGlow.value
                        }
                        SequentialAnimation {
                            running: win.active; loops: Animation.Infinite
                            NumberAnimation { target: titleGlow; property: "value"; to: 1.0; duration: 1800; easing.type: Easing.InOutSine }
                            NumberAnimation { target: titleGlow; property: "value"; to: 0.35; duration: 1800; easing.type: Easing.InOutSine }
                        }
                        QtObject { id: titleGlow; property real value: 0.6 }
                    }
                    Repeater {
                        model: win.sections
                        delegate: Button {
                            id: navBtn
                            required property string modelData
                            required property int index
                            objectName: "nav-" + index
                            Layout.fillWidth: true
                            text: modelData
                            flat: win.section !== index
                            highlighted: win.section === index
                            focusPolicy: Qt.NoFocus
                            Material.roundedScale: theme.radius
                            onClicked: win.section = index
                            contentItem: Label {
                                text: navBtn.text
                                font: navBtn.font
                                color: win.section === navBtn.index ? theme.accentForeground : theme.foreground
                                horizontalAlignment: Text.AlignLeft
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                    Label {
                        Layout.fillWidth: true
                        text: backend.engineRunning ? qsTr("Engine running") : qsTr("Engine stopped")
                        color: backend.engineRunning ? theme.colors.green : theme.colors.red
                        font.pixelSize: 12
                    }
                    Label { Layout.fillWidth: true; text: qsTr("Changes apply live"); color: theme.colors.muted; font.pixelSize: 12 }
                }
            }

            // Pages
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Rectangle {
                    visible: backend.error !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: errorLabel.implicitHeight + 16
                    color: theme.colors.red
                    Label { id: errorLabel; anchors.fill: parent; anchors.margins: 8; text: backend.error; color: theme.accentForeground; wrapMode: Text.Wrap }
                }

                // What the wallpaper looks like with the current settings.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 150
                    Layout.leftMargin: 24; Layout.rightMargin: 24; Layout.topMargin: 16
                    color: "black"
                    radius: theme.radius
                    border.color: theme.colors.selection
                    WarpPreview {
                        id: preview
                        objectName: "livePreview"
                        anchors.fill: parent; anchors.margins: 1
                        running: win.active
                    }
                    Row {
                        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 8
                        spacing: 6
                        Repeater {
                            model: [ { t: qsTr("Jump"), e: "jump" }, { t: qsTr("Pulse"), e: "pulse" }, { t: qsTr("Alert"), e: "alert" } ]
                            delegate: Button {
                                required property var modelData
                                objectName: "try-" + modelData.e
                                text: modelData.t; flat: true; focusPolicy: Qt.NoFocus
                                Material.roundedScale: theme.radius
                                onClicked: win.tryEffect(modelData.e)
                            }
                        }
                    }
                    Label {
                        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 8
                        text: qsTr("Live preview")
                        font.pixelSize: 11; font.letterSpacing: 1
                        color: theme.accent
                    }
                }

                StackLayout {
                    id: pages
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: win.section
                    Connections {
                        target: win
                        function onSectionChanged() { pageIn.restart() }
                    }
                    ParallelAnimation {
                        id: pageIn
                        NumberAnimation { target: pages; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
                        NumberAnimation { target: pages; property: "Layout.topMargin"; from: 14; to: 0; duration: 260; easing.type: Easing.OutCubic }
                    }

                    // 1 Scene
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 18
                                RowLayout { Layout.fillWidth: true
                                    Label { text: qsTr("Scene"); font.pixelSize: 22; font.bold: true; Layout.fillWidth: true }
                                    Button { objectName: "randomLook"; text: qsTr("Surprise me"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; enabled: backend.cliAvailable; onClicked: backend.randomLook() }
                                }
                                Label { text: qsTr("A scene sets the whole look at once: the direction of travel, the tunnel, the clouds and the lens. Tune it afterwards on the Look page."); color: theme.colors.muted; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                Flow { Layout.fillWidth: true; spacing: 12
                                    Repeater {
                                        model: [ { id: "hyperspace", name: qsTr("Hyperspace"), sub: qsTr("Streaks and a bright core") },
                                                 { id: "warp", name: qsTr("Warp"), sub: qsTr("Streaks inside an energy tunnel") },
                                                 { id: "wormhole", name: qsTr("Wormhole"), sub: qsTr("A swirling tunnel, few stars") },
                                                 { id: "stream", name: qsTr("Stream"), sub: qsTr("Stars flying past sideways") },
                                                 { id: "ascent", name: qsTr("Ascent"), sub: qsTr("Stars rising past you") },
                                                 { id: "reverse", name: qsTr("Reverse"), sub: qsTr("Stars rushing away") },
                                                 { id: "drift", name: qsTr("Drift"), sub: qsTr("Sublight, nebula and calm") },
                                                 { id: "eclipse", name: qsTr("Eclipse"), sub: qsTr("An empty center with a glowing ring") } ]
                                        delegate: Button {
                                            id: sceneCard
                                            required property var modelData
                                            objectName: "scene-" + modelData.id
                                            readonly property bool selected: (backend.settings.scene || "hyperspace") === modelData.id
                                            implicitWidth: 190; implicitHeight: 70
                                            focusPolicy: Qt.NoFocus
                                            Material.roundedScale: theme.radius
                                            onClicked: backend.applyScene(modelData.id)
                                            background: Rectangle {
                                                radius: theme.radius; color: Qt.rgba(0, 0, 0, 0.4)
                                                border.width: sceneCard.selected ? 2 : 1
                                                border.color: sceneCard.selected ? theme.accent : theme.colors.selection
                                            }
                                            contentItem: ColumnLayout { spacing: 2
                                                Label { text: sceneCard.modelData.name; font.bold: true; color: sceneCard.selected ? theme.accent : theme.foreground }
                                                Label { text: sceneCard.modelData.sub; font.pixelSize: 11; color: theme.colors.muted; elide: Text.ElideRight; Layout.fillWidth: true }
                                            }
                                        }
                                    }
                                }
                                OptChoice { objectName: "flow"; label: qsTr("Direction of travel"); key: "flow"; fallback: "out"
                                    options: [ { text: qsTr("Toward you"), value: "out" }, { text: qsTr("Away from you"), value: "in" },
                                               { text: qsTr("Left"), value: "left" }, { text: qsTr("Right"), value: "right" },
                                               { text: qsTr("Up"), value: "up" }, { text: qsTr("Down"), value: "down" } ] }
                                OptSlider { label: qsTr("Warp level"); key: "warp"; from: 0; to: 1; step: 0.05; fallback: 0.85 }
                                OptSlider { label: qsTr("Star speed"); key: "speed"; from: 0.2; to: 3; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Vanishing point, across"); key: "centerX"; from: 0.1; to: 0.9; step: 0.05; fallback: 0.5 }
                                OptSlider { label: qsTr("Vanishing point, down"); key: "centerY"; from: 0.1; to: 0.9; step: 0.05; fallback: 0.5 }
                            } } }

                    // 2 Drive & colors
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 20
                                Label { text: qsTr("Drive & colors"); font.pixelSize: 22; font.bold: true }
                                Label { text: qsTr("A drive recolors the warp and the whole desktop theme together."); color: theme.colors.muted; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                Flow { Layout.fillWidth: true; spacing: 14
                                    Repeater {
                                        model: [ { name: qsTr("Hyperspace"), id: "hyperspace", c: "#7cc4ff" }, { name: qsTr("Warp"), id: "warp", c: "#29d9ff" },
                                                 { name: qsTr("Redshift"), id: "redshift", c: "#ff4455" }, { name: qsTr("Tachyon"), id: "tachyon", c: "#c77dff" },
                                                 { name: qsTr("Amber"), id: "amber", c: "#ffb938" }, { name: qsTr("Verdant"), id: "verdant", c: "#2dff9a" },
                                                 { name: qsTr("Neon"), id: "neon", c: "#ff4fa8" }, { name: qsTr("Void"), id: "void", c: "#e6e6e6" } ]
                                        delegate: Button {
                                            required property var modelData
                                            objectName: "drive-" + modelData.id
                                            id: driveCard
                                            readonly property bool selected: (backend.settings.drive || "hyperspace") === modelData.id
                                            implicitWidth: 130; implicitHeight: 88
                                            focusPolicy: Qt.NoFocus
                                            Material.roundedScale: theme.radius
                                            hoverEnabled: true
                                            scale: hovered ? 1.06 : 1
                                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                            onClicked: backend.applyDrive(modelData.id)
                                            background: Rectangle {
                                                radius: theme.radius; color: Qt.rgba(0, 0, 0, 0.5)
                                                border.width: driveCard.selected ? 3 : 1
                                                border.color: modelData.c
                                                layer.enabled: driveCard.selected || driveCard.hovered
                                                layer.effect: MultiEffect {
                                                    shadowEnabled: true; shadowColor: modelData.c; shadowBlur: 1.0
                                                    shadowOpacity: driveCard.selected ? 0.9 : 0.5
                                                }
                                            }
                                            contentItem: ColumnLayout {
                                                Rectangle { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17; color: modelData.c }
                                                Label { Layout.alignment: Qt.AlignHCenter; text: modelData.name; color: modelData.c; font.bold: true }
                                            }
                                        }
                                    }
                                }
                                Label { text: qsTr("Custom colors"); font.bold: true; color: theme.accent; Layout.topMargin: 6 }
                                OptColor { label: qsTr("Star color"); key: "color"; fallback: "cfe6ff" }
                                OptColor { label: qsTr("Accent A"); key: "accentA"; fallback: "6fa8ff" }
                                OptColor { label: qsTr("Accent B"); key: "accentB"; fallback: "ffd9a0" }
                                OptColor { label: qsTr("Nebula, first"); key: "nebulaA"; fallback: "0b1d4a" }
                                OptColor { label: qsTr("Nebula, second"); key: "nebulaB"; fallback: "1a0f3d" }
                                OptColor { label: qsTr("Alert color"); key: "alertColor"; fallback: "ff3b30" }
                                OptSlider { label: qsTr("Accent stars"); key: "accentPct"; from: 0; to: 0.5; step: 0.02; fallback: 0.08 }
                                OptSwitch { label: qsTr("Night shift"); hint: qsTr("Shifts the stars toward amber in the evening and at night."); key: "nightShift"; fallback: false }
                            } } }

                    // 3 Look
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 16
                                Label { text: qsTr("Look"); font.pixelSize: 22; font.bold: true }
                                OptSlider { label: qsTr("Star density"); key: "density"; from: 0.1; to: 1; step: 0.05; fallback: 0.6 }
                                OptSlider { label: qsTr("Depth layers"); key: "layers"; from: 1; to: 5; step: 1; fallback: 4 }
                                OptSlider { label: qsTr("Streak length"); key: "streak"; from: 0.2; to: 3; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Star size"); key: "size"; from: 0.4; to: 3; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Glow"); key: "glow"; from: 0; to: 2; step: 0.1; fallback: 0.6 }
                                OptSlider { label: qsTr("Core light"); key: "core"; from: 0; to: 2.5; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Energy tunnel"); key: "tunnel"; from: 0; to: 1; step: 0.05; fallback: 0.15 }
                                OptSlider { label: qsTr("Tunnel speed"); key: "tunnelSpeed"; from: 0.1; to: 4; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Tunnel brightness"); key: "tunnelBright"; from: 0.2; to: 2.5; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Star brightness"); key: "stars"; from: 0; to: 1.5; step: 0.05; fallback: 1 }
                                OptSlider { label: qsTr("Tunnel twist"); key: "twist"; from: -1.5; to: 1.5; step: 0.05; fallback: 0 }
                                OptSlider { label: qsTr("Nebula"); key: "nebula"; from: 0; to: 1; step: 0.05; fallback: 0.25 }
                                OptSlider { label: qsTr("Lens flare"); key: "flare"; from: 0; to: 1; step: 0.05; fallback: 0.3 }
                                OptSlider { label: qsTr("Camera roll"); key: "roll"; from: -2; to: 2; step: 0.1; fallback: 0 }
                                OptSlider { label: qsTr("Engine rumble"); key: "rumble"; from: 0; to: 1; step: 0.05; fallback: 0.1 }
                                Label { text: qsTr("Empty center"); font.pixelSize: 16; font.bold: true; Layout.topMargin: 8 }
                                OptSlider { label: qsTr("Hole size"); key: "hole"; from: 0; to: 0.7; step: 0.01; fallback: 0 }
                                OptSlider { label: qsTr("Ring glow"); key: "ringGlow"; from: 0; to: 2.5; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Ring softness"); key: "ringWidth"; from: 0.02; to: 0.3; step: 0.01; fallback: 0.08 }
                                OptSwitch { label: qsTr("Warp readout"); hint: qsTr("A small WARP 7.4 readout in the corner."); key: "hud"; fallback: false }
                                Label { text: qsTr("Lens"); font.bold: true; color: theme.accent; Layout.topMargin: 10 }
                                OptSlider { label: qsTr("Chromatic aberration"); key: "aberration"; from: 0; to: 1; step: 0.05; fallback: 0.2 }
                                OptSlider { label: qsTr("Vignette"); key: "vignette"; from: 0; to: 1; step: 0.05; fallback: 0.3 }
                                OptSlider { label: qsTr("Scanlines"); key: "scanlines"; from: 0; to: 0.5; step: 0.05; fallback: 0 }
                                OptSlider { label: qsTr("Film grain"); key: "grain"; from: 0; to: 1; step: 0.05; fallback: 0 }
                            } } }

                    // 4 Triggers
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 18
                                Label { text: qsTr("Triggers"); font.pixelSize: 22; font.bold: true }
                                Label { text: qsTr("Choose what each event does to the warp. Any event can fire any effect."); color: theme.colors.muted; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                OptChoice { objectName: "onNotify"; label: qsTr("A notification arrives"); key: "onNotify"; fallback: "pulse"; options: win.effectOptions }
                                OptChoice { objectName: "onWorkspace"; label: qsTr("You switch workspace"); key: "onWorkspace"; fallback: "pulse"; options: win.effectOptions }
                                OptChoice { objectName: "onWindow"; label: qsTr("A window opens"); key: "onWindow"; fallback: "off"; options: win.effectOptions }
                                OptChoice { objectName: "onUnlock"; label: qsTr("You unlock the screen"); key: "onUnlock"; fallback: "off"; options: win.effectOptions }
                                OptChoice { objectName: "onPower"; label: qsTr("Power is plugged or unplugged"); key: "onPower"; fallback: "off"; options: win.effectOptions }
                                OptSlider { label: qsTr("Effect strength"); key: "effectStrength"; from: 0.2; to: 2; step: 0.1; fallback: 1 }
                                OptSlider { label: qsTr("Drop-out length (seconds)"); key: "dropoutHold"; from: 1; to: 30; step: 1; fallback: 6 }
                                Label { text: qsTr("Try an effect"); font.bold: true; color: theme.accent; Layout.topMargin: 6 }
                                Flow { Layout.fillWidth: true; spacing: 8
                                    Repeater {
                                        model: [ { t: qsTr("Jump"), e: "jump" }, { t: qsTr("Warp pulse"), e: "pulse" }, { t: qsTr("Flash"), e: "flash" },
                                                 { t: qsTr("Shake"), e: "shake" }, { t: qsTr("Drop out"), e: "dropout" }, { t: qsTr("Red alert"), e: "alert" } ]
                                        delegate: Button { required property var modelData; objectName: "fire-" + modelData.e; text: modelData.t
                                            focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: win.tryEffect(modelData.e) }
                                    }
                                }
                                Label { text: qsTr("The buttons play in the preview above, and on your wallpaper when the engine is running."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                            } } }

                    // 5 Reactions
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 18
                                Label { text: qsTr("Reactions"); font.pixelSize: 22; font.bold: true }
                                Label { text: qsTr("The warp can follow what your machine is doing."); color: theme.colors.muted; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                OptSwitch { objectName: "reactCpuSwitch"; label: qsTr("CPU load"); hint: qsTr("Warp rises when the processor is busy."); key: "reactCpu"; fallback: false }
                                OptSlider { label: qsTr("CPU strength"); key: "cpuGain"; from: 0.2; to: 3; step: 0.1; fallback: 1 }
                                OptSwitch { label: qsTr("Network traffic"); hint: qsTr("Warp rises with downloads and uploads."); key: "reactNet"; fallback: false }
                                OptSlider { label: qsTr("Network strength"); key: "netGain"; from: 0.2; to: 3; step: 0.1; fallback: 1 }
                                OptSwitch { label: qsTr("Low battery"); hint: qsTr("Red alert pulses when the battery is low and not charging."); key: "reactBattery"; fallback: true }
                                OptSlider { label: qsTr("Battery threshold"); key: "batteryLow"; from: 5; to: 60; step: 5; fallback: 20 }
                                OptSwitch { objectName: "reactIdle"; label: qsTr("Idle"); hint: qsTr("Go to full warp when you have been away for a while."); key: "reactIdle"; fallback: false }
                                OptChoice { visible: backend.settings.reactIdle === true; label: qsTr("Idle after"); key: "idleAfter"; fallback: 120
                                    options: [ { text: qsTr("1 minute"), value: 60 }, { text: qsTr("2 minutes"), value: 120 }, { text: qsTr("5 minutes"), value: 300 }, { text: qsTr("15 minutes"), value: 900 } ] }
                                OptSwitch { objectName: "cycleSwitch"; label: qsTr("Cinematic mode"); hint: qsTr("Every so often, drop out of warp (or jump) and come back."); key: "cycle"; fallback: false }
                                OptChoice { visible: backend.settings.cycle === true; label: qsTr("Every"); key: "cycleEvery"; fallback: 90
                                    options: [ { text: qsTr("30 seconds"), value: 30 }, { text: qsTr("1 minute"), value: 60 }, { text: qsTr("3 minutes"), value: 180 }, { text: qsTr("10 minutes"), value: 600 } ] }
                                OptChoice { visible: backend.settings.cycle === true; label: qsTr("Doing a"); key: "cycleEffect"; fallback: "dropout"
                                    options: [ { text: qsTr("Drop out"), value: "dropout" }, { text: qsTr("Jump"), value: "jump" } ] }
                            } } }

                    // 6 Performance
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 18
                                Label { text: qsTr("Performance"); font.pixelSize: 22; font.bold: true }
                                OptChoice { label: qsTr("Frame rate"); key: "fps"; fallback: 0
                                    options: [ { text: qsTr("Match display"), value: 0 }, { text: qsTr("60 fps"), value: 60 }, { text: qsTr("30 fps"), value: 30 } ] }
                                OptChoice { label: qsTr("Render scale"); key: "resolution"; fallback: 1
                                    options: [ { text: qsTr("Full"), value: 1 }, { text: qsTr("Three quarters"), value: 0.75 }, { text: qsTr("Half"), value: 0.5 } ] }
                                OptSwitch { objectName: "saveOnBattery"; label: qsTr("Save power on battery"); hint: qsTr("Drops to 30 fps and a lighter render while unplugged."); key: "saveOnBattery"; fallback: true }
                                OptSwitch { label: qsTr("Pause behind a fullscreen window"); hint: qsTr("The warp keeps running in the gaps between windows."); key: "pauseFullscreen"; fallback: true }
                                OptSwitch { label: qsTr("Pause while locked"); key: "pauseLocked"; fallback: true }
                                Label { text: qsTr("Fewer depth layers and no aberration make it lighter on the GPU."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                            } } }

                    // 7 Random and profiles
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 16
                                Label { text: qsTr("Random"); font.pixelSize: 22; font.bold: true }
                                Label { text: qsTr("Rolls a new look: scene, palette, stars, tunnel, lens and motion. Reactions and performance are never touched."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                RowLayout { spacing: 12
                                    Button { id: randomButton; objectName: "randomize"; text: qsTr("Randomize now"); highlighted: true; enabled: backend.cliAvailable; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.randomLook()
                                        contentItem: Label { text: randomButton.text; font: randomButton.font; color: theme.accentForeground; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                                    Button { objectName: "undoRandom"; text: qsTr("Undo"); flat: true; enabled: backend.cliAvailable; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.undoRandom() }
                                }
                                OptSlider { objectName: "randomVariance"; label: qsTr("How wild"); key: "randomVariance"; from: 0; to: 1; step: 0.05; fallback: 0.6 }
                                Label { text: qsTr("Low keeps the scene and nudges the sliders. High changes the scene and palette and throws the sliders anywhere."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                Label { text: qsTr("Keep these as they are"); font.pixelSize: 14; font.bold: true }
                                Flow { Layout.fillWidth: true; spacing: 8
                                    Repeater {
                                        model: [ { id: "colors", name: qsTr("Palette") }, { id: "scene", name: qsTr("Scene") }, { id: "stars", name: qsTr("Stars") },
                                                 { id: "tunnel", name: qsTr("Tunnel and nebula") }, { id: "lens", name: qsTr("Lens") }, { id: "motion", name: qsTr("Motion") },
                                                 { id: "ring", name: qsTr("Empty center") } ]
                                        delegate: CheckBox {
                                            required property var modelData
                                            objectName: "lock-" + modelData.id
                                            text: modelData.name
                                            focusPolicy: Qt.NoFocus
                                            checked: (backend.settings.randomLock || []).indexOf(modelData.id) >= 0
                                            onToggled: {
                                                const now = (backend.settings.randomLock || []).slice()
                                                const at = now.indexOf(modelData.id)
                                                if (checked && at < 0) now.push(modelData.id)
                                                if (!checked && at >= 0) now.splice(at, 1)
                                                backend.setValue("randomLock", now)
                                            }
                                        }
                                    }
                                }
                                OptChoice { objectName: "randomEvery"; label: qsTr("Change the look by itself"); key: "randomEvery"; fallback: "off"
                                    options: [ { text: qsTr("Never"), value: "off" }, { text: qsTr("At login"), value: "login" }, { text: qsTr("Daily"), value: "daily" },
                                               { text: qsTr("Weekly"), value: "weekly" }, { text: qsTr("Monthly"), value: "monthly" } ] }
                                Label { visible: (backend.settings.randomEvery || "off") !== "off"; text: qsTr("A new palette and look are picked on that schedule while the engine is running. Anything you keep above stays put."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true }

                                Label { text: qsTr("Profiles"); font.pixelSize: 22; font.bold: true; Layout.topMargin: 16 }
                                RowLayout { Layout.fillWidth: true; spacing: 12
                                    TextField { id: profileName; objectName: "profileName"; Layout.fillWidth: true; placeholderText: qsTr("Name for the current look"); Material.roundedScale: theme.radius
                                        onAccepted: saveButton.clicked() }
                                    Button { id: saveButton; objectName: "saveProfile"; text: qsTr("Save"); highlighted: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius
                                        onClicked: { backend.saveProfile(profileName.text); profileName.text = "" }
                                        contentItem: Label { text: saveButton.text; font: saveButton.font; color: theme.accentForeground; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter } }
                                }
                                Label { visible: backend.profiles.length === 0; text: qsTr("No saved profiles yet."); color: theme.colors.muted }
                                Repeater {
                                    model: backend.profiles
                                    delegate: RowLayout {
                                        required property string modelData
                                        Layout.fillWidth: true; spacing: 8
                                        Label { text: modelData; Layout.fillWidth: true; elide: Text.ElideRight }
                                        Button { objectName: "load-" + modelData; text: qsTr("Load"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.loadProfile(modelData) }
                                        Button { objectName: "delete-" + modelData; text: qsTr("Delete"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.deleteProfile(modelData) }
                                    }
                                }
                            } } }

                    // 8 Engine
                    Page { background: null
                        ScrollView { anchors.fill: parent; anchors.margins: 24; contentWidth: availableWidth
                            ColumnLayout { width: parent.width; spacing: 20
                                Label { text: qsTr("Engine"); font.pixelSize: 22; font.bold: true }
                                Label { objectName: "engineState"; text: backend.engineRunning ? qsTr("The warp engine is running.") : qsTr("The warp engine is stopped."); wrapMode: Text.Wrap; Layout.fillWidth: true }
                                Label { visible: !backend.cliAvailable; text: qsTr("The warpchy command was not found, so engine and drive controls are unavailable."); color: theme.colors.red; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                RowLayout { spacing: 12
                                    Button { objectName: "startEngine"; text: qsTr("Start"); highlighted: !backend.engineRunning; enabled: !backend.engineRunning; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.startEngine() }
                                    Button { objectName: "stopEngine"; text: qsTr("Stop"); enabled: backend.engineRunning; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.stopEngine() }
                                }
                                Label { text: qsTr("With the theme"); font.pixelSize: 16; font.bold: true; Layout.topMargin: 8 }
                                RowLayout { Layout.fillWidth: true
                                    ColumnLayout { Layout.fillWidth: true; spacing: 2
                                        Label { text: qsTr("Run only while the Warpchy theme is active"); Layout.fillWidth: true; wrapMode: Text.Wrap }
                                        Label { text: qsTr("Switching to another theme stops the engine and releases the key. Switching back starts it again."); color: theme.colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true } }
                                    Switch { objectName: "followSwitch"; checked: backend.followTheme; focusPolicy: Qt.NoFocus; onToggled: backend.setFollowTheme(checked) } }
                                RowLayout { Layout.fillWidth: true
                                    Label { text: qsTr("Start when you log in"); Layout.fillWidth: true }
                                    Switch { objectName: "autostartSwitch"; checked: backend.autostart; focusPolicy: Qt.NoFocus; onToggled: backend.setAutostart(checked) } }
                                RowLayout { Layout.fillWidth: true
                                    Label { text: backend.keybindKey !== "" ? qsTr("Open Warpchy Helm with %1").arg(backend.keybindKey) : qsTr("Open Warpchy Helm with a key"); Layout.fillWidth: true; wrapMode: Text.Wrap }
                                    Switch { objectName: "keybindSwitch"; checked: backend.keybindOn; focusPolicy: Qt.NoFocus; onToggled: backend.setKeybind(checked) } }
                                Label { text: qsTr("Terminal screensaver"); font.pixelSize: 16; font.bold: true; Layout.topMargin: 8 }
                                OptSwitch { objectName: "screensaverSwitch"; label: qsTr("Start the warp in a terminal when idle"); key: "screensaver"; fallback: false
                                    hint: qsTr("Opens a fullscreen terminal on every monitor. Any key or mouse movement closes it. Omarchy's own screensaver runs first unless you turn it off.") }
                                OptChoice { objectName: "screensaverAfter"; visible: backend.settings.screensaver === true; label: qsTr("Start after"); key: "screensaverAfter"; fallback: 300
                                    options: [ { text: qsTr("2 min"), value: 120 }, { text: qsTr("5 min"), value: 300 }, { text: qsTr("10 min"), value: 600 },
                                               { text: qsTr("15 min"), value: 900 }, { text: qsTr("30 min"), value: 1800 } ] }
                                Button { objectName: "tryScreensaver"; text: qsTr("Try it now"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: backend.tryScreensaver() }
                                Button { objectName: "resetDefaults"; text: qsTr("Reset every setting"); flat: true; focusPolicy: Qt.NoFocus; Material.roundedScale: theme.radius; onClicked: resetDialog.open() }
                            } } }
                }
            }
        }
    }

    Dialog {
        id: resetDialog
        objectName: "resetDialog"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        title: qsTr("Reset every setting?")
        standardButtons: Dialog.Cancel | Dialog.Ok
        Material.roundedScale: theme.radius
        onAccepted: backend.resetDefaults()
    }

    Popup {
        id: help
        objectName: "help"
        anchors.centerIn: Overlay.overlay
        modal: true
        focus: true
        padding: 24
        background: Rectangle { color: theme.background; border.color: theme.colors.selection; radius: theme.radius }

        ColumnLayout {
            spacing: 8
            LayoutMirroring.enabled: win.rightToLeft
            LayoutMirroring.childrenInherit: true
            Repeater {
                model: [
                    { keys: "1-8", action: qsTr("Jump to a section") },
                    { keys: "↑ ↓", action: qsTr("Previous or next section") },
                    { keys: "?", action: qsTr("Show or hide the shortcuts") },
                    { keys: "Q", action: qsTr("Quit") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    spacing: 24
                    Label { Layout.preferredWidth: 64; text: modelData.keys; color: theme.accent; font.bold: true }
                    Label { text: modelData.action }
                }
            }
        }
    }
}
