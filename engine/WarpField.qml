import QtQuick

// The warp itself: one shader, driven by a config and a few live values. The wallpaper engine and
// Warpchy Helm's preview both use this file (CMake copies it into the app), so what the app shows
// is what the desktop shows.
Item {
    id: f

    property var cfg: ({})
    property real warp: 0.8          // effective warp, 0..1, after reactions and effects
    property real flash: 0
    property real shake: 0
    property real alert: 0
    property real dpr: 1
    property bool running: true
    property real zoom: 1            // the preview draws a wider view; 1 on the desktop
    property bool hudAllowed: true
    clip: true

    function opt(k, d) { return cfg[k] !== undefined ? cfg[k] : d }
    function hex(h, d) {
        h = (h || d).replace("#", "")
        return Qt.vector4d(parseInt(h.substr(0, 2), 16) / 255, parseInt(h.substr(2, 2), 16) / 255, parseInt(h.substr(4, 2), 16) / 255, 1)
    }

    // Distance travelled grows with warp, so changing warp never makes the stars jump.
    property real clock: 0
    property real travel: 0
    property real tunnelTravel: 0
    readonly property real baseCruise: 0.035 + 0.95 * Math.pow(warp, 1.6)
    readonly property real cruise: opt("speed", 1.0) * baseCruise                  // the stars
    readonly property real tunnelCruise: opt("tunnelSpeed", 1.0) * baseCruise      // the tunnel, on its own
    function advance(dt) { clock += dt; travel += dt * cruise; tunnelTravel += dt * tunnelCruise }

    FrameAnimation {
        running: f.running && f.visible && f.opt("fps", 0) <= 0
        onTriggered: f.advance(frameTime)
    }
    Timer {
        running: f.running && f.visible && f.opt("fps", 0) > 0
        interval: 1000 / Math.max(1, f.opt("fps", 30)); repeat: true
        onTriggered: f.advance(interval / 1000)
    }

    readonly property real resScale: Math.max(0.3, Math.min(1, opt("resolution", 1.0)))
    readonly property real shakeAmt: (shake + opt("rumble", 0.0) * warp) * 0.015

    ShaderEffect {
        id: fx
        anchors.fill: parent
        // Below full resolution the shader draws into a smaller buffer that is scaled up.
        layer.enabled: f.resScale < 0.99
        layer.smooth: true
        layer.textureSize: Qt.size(Math.max(1, width * f.dpr * f.resScale), Math.max(1, height * f.dpr * f.resScale))
        property vector2d res: Qt.vector2d(width * f.dpr * (f.resScale < 0.99 ? f.resScale : 1), height * f.dpr * (f.resScale < 0.99 ? f.resScale : 1))
        property vector2d center: Qt.vector2d(f.opt("centerX", 0.5), f.opt("centerY", 0.5))
        property vector2d shakeOff: Qt.vector2d(Math.sin(f.clock * 41.3) * f.shakeAmt, Math.cos(f.clock * 57.7) * f.shakeAmt)
        property real time: f.clock
        property real travel: f.travel
        property real tunnelTravel: f.tunnelTravel
        property real tunnelBright: f.opt("tunnelBright", 1.0)
        property real starGain: f.opt("stars", 1.0)
        property real hole: f.opt("hole", 0.0)
        property real ringGlow: f.opt("ringGlow", 1.0)
        property real ringWidth: f.opt("ringWidth", 0.08)
        property real warp: f.warp
        property real density: f.opt("density", 0.6)
        property real layers: f.opt("layers", 4)
        property real size: f.opt("size", 1.0) * f.zoom
        property real streak: f.opt("streak", 1.0)
        property real glow: f.opt("glow", 0.6)
        property real core: f.opt("core", 1.0)
        property real tunnel: f.opt("tunnel", 0.2)
        property real twist: f.opt("twist", 0.0)
        property real rollA: f.clock * f.opt("roll", 0.0) * 0.15
        property real nebula: f.opt("nebula", 0.3)
        property real flare: f.opt("flare", 0.3)
        property real aberr: f.opt("aberration", 0.2)
        property real vignette: f.opt("vignette", 0.3)
        property real scan: f.opt("scanlines", 0.0)
        property real grain: f.opt("grain", 0.0)
        property real flash: f.flash
        property real alert: f.alert
        property real flow: Math.max(0, ["out", "in", "left", "right", "up", "down"].indexOf(f.opt("flow", "out")))
        property real accentPct: f.opt("accentPct", 0.08)
        property vector4d colStar: f.hex(f.opt("color", ""), "cfe6ff")
        property vector4d colA: f.hex(f.opt("accentA", ""), "6fa8ff")
        property vector4d colB: f.hex(f.opt("accentB", ""), "ffd9a0")
        property vector4d colNebA: f.hex(f.opt("nebulaA", ""), "0b1d4a")
        property vector4d colNebB: f.hex(f.opt("nebulaB", ""), "1a0f3d")
        property vector4d colAlert: f.hex(f.opt("alertColor", ""), "ff3b30")
        fragmentShader: Qt.resolvedUrl("warp.frag.qsb")
    }

    // An optional readout, for the bridge feeling.
    Text {
        visible: f.hudAllowed && f.opt("hud", false)
        anchors.left: parent.left; anchors.bottom: parent.bottom
        anchors.margins: 18
        font.family: f.opt("font", "monospace"); font.pixelSize: 14; font.letterSpacing: 3
        color: Qt.rgba(fx.colStar.x, fx.colStar.y, fx.colStar.z, 0.75)
        text: "WARP " + (f.warp < 0.02 ? "0.0 · SUBLIGHT" : (1 + f.warp * 8.9).toFixed(1))
    }
}
