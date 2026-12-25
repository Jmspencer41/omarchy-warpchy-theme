import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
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
  // Sensors. Nothing here polls a helper script: CPU, network and battery are read straight from
  // /proc and /sys (and only when something uses them), fullscreen windows are looked up when
  // Hyprland says something changed, and the lock state is asked for every few seconds.
  // Test hooks: WARPCHY_BAT (a fake battery directory) and WARPCHY_LOCKED_FILE (locked while it exists).
  // ------------------------------------------------------------------
  property real cpu: 0
  property real net: 0
  property real battery: 100
  // Unplugging is noticed the moment UPower says so (a D-Bus signal); the battery files are a fallback
  // and what the tests fake.
  property bool fileDischarging: false
  readonly property bool fake: Quickshell.env("WARPCHY_BAT") !== null && Quickshell.env("WARPCHY_BAT") !== ""
  readonly property bool charging: !(fileDischarging || (!fake && UPower.onBattery))
  property var covered: []          // monitors that have a fullscreen window on them
  property bool locked: false

  property string batDir: Quickshell.env("WARPCHY_BAT") || ""
  Process {
    id: batFind
    command: ["bash", "-c", "ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1"]
    stdout: SplitParser { onRead: line => root.batDir = line.trim() }
  }
  Component.onCompleted: { if (batDir === "") batFind.running = true; coverTimer.restart(); lockTimer.restart() }

  FileView { id: capFile;  path: root.batDir ? root.batDir + "/capacity" : ""
    onLoaded: { const v = parseInt(text()); if (!isNaN(v)) root.battery = v } }
  FileView { id: statusFile; path: root.batDir ? root.batDir + "/status" : ""
    onLoaded: root.fileDischarging = text().trim() === "Discharging" }

  property var lastStat: null
  FileView { id: statFile; path: "/proc/stat"
    onLoaded: {
      const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
      const total = f.reduce((x, y) => x + y, 0), idle = f[3] + (f[4] || 0)
      if (root.lastStat) { const dt = total - root.lastStat[0]; if (dt > 0) root.cpu = Math.max(0, Math.min(1, 1 - (idle - root.lastStat[1]) / dt)) }
      root.lastStat = [total, idle]
    } }
  property var lastNet: null
  FileView { id: netFile; path: "/proc/net/dev"
    onLoaded: {
      let sum = 0
      for (const line of text().split("\n").slice(2)) {
        const m = line.trim().split(/[:\s]+/)
        if (m.length < 10 || m[0] === "lo" || /^(veth|docker|br-)/.test(m[0])) continue
        sum += Number(m[1]) + Number(m[9])
      }
      const now = Date.now()
      if (root.lastNet) root.net = Math.max(0, (sum - root.lastNet[0]) / ((now - root.lastNet[1]) / 1000))
      root.lastNet = [sum, now]
    } }

  Timer {
    interval: 1000; running: true; repeat: true
    onTriggered: {
      if (root.batDir) { capFile.reload(); statusFile.reload() }
      if (root.opt("reactCpu", false)) statFile.reload(); else { root.lastStat = null; root.cpu = 0 }
      if (root.opt("reactNet", false)) netFile.reload(); else { root.lastNet = null; root.net = 0 }
    }
  }

  // Fullscreen: ask Hyprland which monitors have a fullscreen window, when something changed.
  Process {
    id: coverProc
    command: ["bash", "-c", "jq -nc --argjson m \"$(hyprctl monitors -j)\" --argjson w \"$(hyprctl workspaces -j)\" '[$m[] | .name as $n | .activeWorkspace.id as $id | select(any($w[]; .id == $id and .hasfullscreen)) | $n]'"]
    stdout: SplitParser { onRead: line => { try { root.covered = JSON.parse(line) } catch (e) {} } }
  }
  Timer { id: coverTimer; interval: 150; onTriggered: if (root.opt("pauseFullscreen", true)) coverProc.running = true }
  Timer { interval: 30000; running: true; repeat: true; onTriggered: coverTimer.restart() }   // safety net

  // Locked: Omarchy's shell knows; asked every 2 s, and only while something cares.
  Process {
    id: lockProc
    command: ["bash", "-c", "if [ -n \"$WARPCHY_LOCKED_FILE\" ]; then [ -e \"$WARPCHY_LOCKED_FILE\" ] && echo true || echo false; else omarchy-shell lock status 2>/dev/null | grep -q '\"locked\":true' && echo true || echo false; fi"]
    stdout: SplitParser { onRead: line => root.locked = line.trim() === "true" }
  }
  Timer {
    id: lockTimer
    interval: 3000; repeat: true
    running: root.opt("pauseLocked", true) || root.opt("onUnlock", "off") !== "off"
    onTriggered: lockProc.running = true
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
      if (["fullscreen", "workspacev2", "focusedmonv2", "openwindow", "closewindow", "movewindowv2", "monitoraddedv2", "monitorremoved", "changefloatingmode"].indexOf(event.name) >= 0) coverTimer.restart()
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

  // What the fields actually draw with: the config, plus the night-shift tint, plus the battery saver
  // (30 fps and a lighter render while unplugged; turn it off with `warpchy set saveOnBattery false`).
  readonly property bool saving: opt("saveOnBattery", true) && !charging
  readonly property var effCfg: {
    if (!saving && hourMix < 0.01) return cfg
    const o = Object.assign({}, cfg)
    if (hourMix >= 0.01) o.color = opt("nightColor", "ffb86b")
    if (saving) {
      const f = opt("fps", 0)
      o.fps = (f > 0 && f < 30) ? f : 30
      o.resolution = Math.min(opt("resolution", 1.0), 0.75)
    }
    return o
  }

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
    function status(): string { return JSON.stringify({ warp: root.warpOut, hold: root.hold, cpu: root.cpu, net: root.net, battery: root.battery, charging: root.charging, saving: root.saving, locked: root.locked, covered: root.covered, alert: Math.max(root.pulse, root.alertV), flash: root.flashV }) }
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

  // Scheduled new looks (randomEvery): the command decides whether one is due, so this only asks.
  Process { id: randomProc; command: [root.home + "/.local/bin/warpchy", "random", "--scheduled"] }
  Timer { interval: 90000; running: true; onTriggered: if (root.opt("randomEvery", "off") !== "off") randomProc.running = true }
  Timer { interval: 1800000; running: true; repeat: true; onTriggered: if (root.opt("randomEvery", "off") !== "off") randomProc.running = true }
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
        cfg: root.effCfg
                warp: root.warpOut
        flash: root.flashV
        shake: root.shakeV
        alert: Math.max(root.pulse, root.alertV)
      }
    }
  }
}
