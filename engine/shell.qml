import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick

ShellRoot {
  id: root

  // ------------------------------------------------------------------
  // Config: ~/.config/warpchy/config.json, reloaded live on every save.
  // ------------------------------------------------------------------
  readonly property string home: Quickshell.env("HOME")
  property var cfg: ({})
  function opt(k, d) { return cfg[k] !== undefined ? cfg[k] : d }

  FileView {
    path: root.home + "/.config/warpchy/config.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: { try { root.cfg = JSON.parse(text()) } catch (e) { console.log("warpchy: config parse error") } }
  }

  function mix(a, b, t) { return a + (b - a) * t }

  // ------------------------------------------------------------------
  // Sensors: cpu, network, battery, fullscreen, locked (one helper emits JSON lines).
  // ------------------------------------------------------------------
  property real cpu: 0
  property real net: 0
  property real battery: 100
  property bool charging: true
  property var covered: []          // monitors that have a fullscreen window on them
  property bool locked: false

  Process {
    running: true
    command: ["bash", Quickshell.shellPath("sensors.sh")]
    stdout: SplitParser {
      onRead: line => {
        try {
          const j = JSON.parse(line)
          root.cpu = j.cpu / 100
          root.net = j.net
          root.battery = j.battery
          root.charging = j.status !== "Discharging"
          root.covered = j.covered || []
          root.locked = j.locked
        } catch (e) {}
      }
    }
  }

  // ------------------------------------------------------------------
  // Triggers. Each event can fire any effect (or none): see fire() below.
  // ------------------------------------------------------------------
  Process {   // a desktop notification
    running: root.opt("onNotify", "pulse") !== "off"
    command: ["dbus-monitor", "--session", "interface='org.freedesktop.Notifications',member='Notify'"]
    stdout: SplitParser { onRead: line => { if (line.indexOf("member=Notify") >= 0) root.fire(root.opt("onNotify", "pulse")) } }
  }
  Connections {   // workspace switches and new windows
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "workspacev2") root.fire(root.opt("onWorkspace", "pulse"))
      else if (event.name === "openwindow") root.fire(root.opt("onWindow", "off"))
    }
  }
  onLockedChanged: if (!locked) fire(opt("onUnlock", "off"))
  onChargingChanged: fire(opt("onPower", "off"))

  // ------------------------------------------------------------------
  // The state of the drive.
  // ------------------------------------------------------------------
  property bool hold: false               // `warpchy engage` pins full warp until `disengage`
  property real burst: 0                  // a short warp spike
  property real dropF: 1                  // 1 = normal, 0 = dropped out of warp
  property real flashV: 0
  property real shakeV: 0
  property real alertV: 0                 // from the alert effect
  property real pulse: 0                  // from a low battery
  property real hourMix: 0
  property real warpEff: 0.8
  property bool idleNow: false

  readonly property real strength: opt("effectStrength", 1.0)
  readonly property bool paused: opt("pauseLocked", true) && locked
  function screenCovered(name) { return opt("pauseFullscreen", true) && covered.indexOf(name) >= 0 }
  readonly property bool batteryLow: opt("reactBattery", true) && !charging && battery <= opt("batteryLow", 20)
  readonly property real netNorm: Math.max(0, Math.min(1, Math.log(1 + net / 1024) / Math.LN10 / 4))

  readonly property real warpTarget: {
    let w = hold ? 1.0 : opt("warp", 0.8)
    if (opt("reactCpu", false)) w += cpu * opt("cpuGain", 1.0) * 0.35
    if (opt("reactNet", false)) w += netNorm * opt("netGain", 1.0) * 0.35
    if (opt("reactIdle", false) && idleNow) w = 1.0
    w += burst * 0.5 * strength
    return Math.max(0, Math.min(1, w))
  }
  readonly property real warpOut: warpEff * dropF

  Timer {
    interval: 33; running: true; repeat: true
    onTriggered: {
      root.warpEff += (root.warpTarget - root.warpEff) * 0.1
      root.burst = Math.max(0, root.burst - 0.03)
      root.pulse = root.batteryLow ? 0.55 + 0.45 * Math.sin(Date.now() / 450) : 0
      const h = new Date().getHours() + new Date().getMinutes() / 60
      const night = (h >= 21.5 || h < 5.5) ? 1 : (h >= 19 && h < 21.5) ? (h - 19) / 2.5 : (h >= 5.5 && h < 7) ? 1 - (h - 5.5) / 1.5 : 0
      root.hourMix = root.opt("nightShift", false) ? night : 0
    }
  }

  // ------------------------------------------------------------------
  // Effects.
  // ------------------------------------------------------------------
  function fire(effect) {
    switch (effect) {
      case "pulse":   burst = 1; break
      case "flash":   flashAnim.restart(); break
      case "shake":   shakeAnim.restart(); break
      case "jump":    jumpAnim.restart(); break
      case "dropout": dropAnim.restart(); break
      case "alert":   alertAnim.restart(); break
    }
  }
  SequentialAnimation {   // stars collapse to points, then everything rushes back with a flash
    id: jumpAnim
    NumberAnimation { target: root; property: "dropF"; to: 0; duration: 420; easing.type: Easing.InQuad }
    PauseAnimation { duration: 220 }
    ParallelAnimation {
      NumberAnimation { target: root; property: "dropF"; to: 1; duration: 900; easing.type: Easing.OutCubic }
      SequentialAnimation {
        NumberAnimation { target: root; property: "flashV"; to: 0.9 * root.strength; duration: 70 }
        NumberAnimation { target: root; property: "flashV"; to: 0; duration: 1000; easing.type: Easing.OutQuad }
      }
      SequentialAnimation {
        NumberAnimation { target: root; property: "shakeV"; to: 1.5 * root.strength; duration: 80 }
        NumberAnimation { target: root; property: "shakeV"; to: 0; duration: 900; easing.type: Easing.OutQuad }
      }
    }
  }
  SequentialAnimation {   // drop out of warp for `dropoutHold` seconds, then re-engage
    id: dropAnim
    NumberAnimation { target: root; property: "dropF"; to: 0; duration: 900; easing.type: Easing.InOutQuad }
    PauseAnimation { duration: root.opt("dropoutHold", 6) * 1000 }
    NumberAnimation { target: root; property: "dropF"; to: 1; duration: 1800; easing.type: Easing.InOutQuad }
  }
  SequentialAnimation {
    id: flashAnim
    NumberAnimation { target: root; property: "flashV"; to: 0.8 * root.strength; duration: 60 }
    NumberAnimation { target: root; property: "flashV"; to: 0; duration: 700; easing.type: Easing.OutQuad }
  }
  SequentialAnimation {
    id: shakeAnim
    NumberAnimation { target: root; property: "shakeV"; to: 1.2 * root.strength; duration: 60 }
    NumberAnimation { target: root; property: "shakeV"; to: 0; duration: 800; easing.type: Easing.OutQuad }
  }
  SequentialAnimation {   // red alert: three slow pulses
    id: alertAnim
    loops: 3
    NumberAnimation { target: root; property: "alertV"; to: 1.0 * root.strength; duration: 450; easing.type: Easing.InOutSine }
    NumberAnimation { target: root; property: "alertV"; to: 0; duration: 450; easing.type: Easing.InOutSine }
  }

  // Cinematic mode: now and then, drop out of warp and come back.
  Timer {
    interval: Math.max(10, root.opt("cycleEvery", 90)) * 1000
    running: root.opt("cycle", false); repeat: true
    onTriggered: root.fire(root.opt("cycleEffect", "dropout"))
  }

  // The commands: `qs -p engine/shell.qml ipc call warpchy <name>`.
  IpcHandler {
    target: "warpchy"
    function jump(): void { root.fire("jump") }
    function pulse(): void { root.fire("pulse") }
    function flash(): void { root.fire("flash") }
    function shake(): void { root.fire("shake") }
    function dropout(): void { root.fire("dropout") }
    function alert(): void { root.fire("alert") }
    function engage(): void { root.hold = true }
    function disengage(): void { root.hold = false }
    function status(): string { return JSON.stringify({ warp: root.warpOut, hold: root.hold, cpu: root.cpu, net: root.net }) }
  }

  // ------------------------------------------------------------------
  // Idle: warp up when the machine has been idle (reactIdle), and the terminal screensaver.
  // ------------------------------------------------------------------
  IdleMonitor {
    enabled: root.opt("reactIdle", false) && !root.locked
    timeout: Math.max(10, root.opt("idleAfter", 120))
    respectInhibitors: false
    onIsIdleChanged: root.idleNow = isIdle
  }
  IdleMonitor {
    enabled: root.opt("screensaver", false) && !root.locked
    timeout: Math.max(30, root.opt("screensaverAfter", 300))
    respectInhibitors: root.opt("screensaverRespectInhibitors", true)
    onIsIdleChanged: {
      if (isIdle) {
        root.saverSince = Date.now()
        saverStart.running = true
      } else if (Date.now() - root.saverSince > 15000) {
        // Opening a window per monitor moves the pointer, which looks like activity. Ignore that
        // for a while; the terminal itself still closes on any key or click.
        saverStop.running = true
      }
    }
  }
  property double saverSince: 0
  Process { id: saverStart; command: [root.home + "/.local/bin/warpchy", "screensaver", "start"] }
  Process { id: saverStop;  command: [root.home + "/.local/bin/warpchy", "screensaver", "stop"] }

  // ------------------------------------------------------------------
  // The wallpaper: one layer-shell window per monitor, behind everything.
  // ------------------------------------------------------------------
  Variants {
    model: Quickshell.screens
    PanelWindow {
      id: win
      required property var modelData
      screen: modelData
      readonly property bool halted: root.paused || root.screenCovered(modelData.name)
      anchors { top: true; bottom: true; left: true; right: true }
      color: "black"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "warpchy-field"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      WarpField {
        anchors.fill: parent
        visible: !win.halted
        running: !win.halted
        dpr: win.screen ? win.screen.devicePixelRatio : 1
        // The night-shift tint is applied here so the whole palette follows the hour.
        cfg: root.hourMix > 0.01 ? Object.assign({}, root.cfg, { color: root.opt("nightColor", "ffb86b") }) : root.cfg
        warp: root.warpOut
        flash: root.flashV
        shake: root.shakeV
        alert: Math.max(root.pulse, root.alertV)
      }
    }
  }
}
