import QtQuick

// The wallpaper's own WarpField, drawn small, driven by the same settings. Effects (jump, flash,
// shake...) can be played here with fire(); the machine-dependent reactions (CPU, network, battery)
// are not previewed.
Item {
    id: root
    property bool running: true
    clip: true

    readonly property var cfg: backend.settings
    property real dropF: 1
    property real burst: 0
    property real flashV: 0
    property real shakeV: 0
    property real alertV: 0

    function fire(effect) {
        switch (effect) {
        case "pulse": pulseAnim.restart(); break
        case "flash": flashAnim.restart(); break
        case "shake": shakeAnim.restart(); break
        case "jump": jumpAnim.restart(); break
        case "dropout": dropAnim.restart(); break
        case "alert": alertAnim.restart(); break
        }
    }

    Rectangle { anchors.fill: parent; color: "black" }
    WarpField {
        objectName: "previewField"
        anchors.fill: parent
        cfg: root.cfg
        running: root.running
        dpr: Screen.devicePixelRatio
        zoom: 0.7
        warp: Math.min(1, (root.cfg.warp !== undefined ? root.cfg.warp : 0.8) + root.burst * 0.5) * root.dropF
        flash: root.flashV
        shake: root.shakeV
        alert: root.alertV
    }

    SequentialAnimation { id: pulseAnim
        NumberAnimation { target: root; property: "burst"; to: 1; duration: 120 }
        NumberAnimation { target: root; property: "burst"; to: 0; duration: 900; easing.type: Easing.OutQuad } }
    SequentialAnimation { id: flashAnim
        NumberAnimation { target: root; property: "flashV"; to: 0.8; duration: 60 }
        NumberAnimation { target: root; property: "flashV"; to: 0; duration: 700; easing.type: Easing.OutQuad } }
    SequentialAnimation { id: shakeAnim
        NumberAnimation { target: root; property: "shakeV"; to: 1.2; duration: 60 }
        NumberAnimation { target: root; property: "shakeV"; to: 0; duration: 800; easing.type: Easing.OutQuad } }
    SequentialAnimation { id: jumpAnim
        NumberAnimation { target: root; property: "dropF"; to: 0; duration: 420; easing.type: Easing.InQuad }
        PauseAnimation { duration: 220 }
        ParallelAnimation {
            NumberAnimation { target: root; property: "dropF"; to: 1; duration: 900; easing.type: Easing.OutCubic }
            SequentialAnimation {
                NumberAnimation { target: root; property: "flashV"; to: 0.9; duration: 70 }
                NumberAnimation { target: root; property: "flashV"; to: 0; duration: 1000; easing.type: Easing.OutQuad } }
            SequentialAnimation {
                NumberAnimation { target: root; property: "shakeV"; to: 1.5; duration: 80 }
                NumberAnimation { target: root; property: "shakeV"; to: 0; duration: 900; easing.type: Easing.OutQuad } }
        } }
    SequentialAnimation { id: dropAnim
        NumberAnimation { target: root; property: "dropF"; to: 0; duration: 900; easing.type: Easing.InOutQuad }
        PauseAnimation { duration: 2500 }
        NumberAnimation { target: root; property: "dropF"; to: 1; duration: 1800; easing.type: Easing.InOutQuad } }
    SequentialAnimation { id: alertAnim; loops: 3
        NumberAnimation { target: root; property: "alertV"; to: 1; duration: 450; easing.type: Easing.InOutSine }
        NumberAnimation { target: root; property: "alertV"; to: 0; duration: 450; easing.type: Easing.InOutSine } }
}
