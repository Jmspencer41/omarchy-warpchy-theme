# Warpchy

**A live warp-drive wallpaper and matching theme for [Omarchy](https://omarchy.org).**
Stars streak past in real time, drawn by your GPU behind your windows. Pick a **scene** (hyperspace,
warp tunnel, wormhole, a sideways stream...) and a **drive** (a palette that recolors the whole
desktop), make workspace switches, notifications and other events fire jumps and flashes, and change
every detail from a terminal menu or a desktop app.

> **Installed this from the Omarchy Theme Marketplace?** That only brings the colors and wallpapers.
> For the live warp drive, the `warpchy` command and the app, run `~/.config/omarchy/themes/warpchy/install.sh` once.

![Warpchy on a desktop](docs/desktop.png)

![A hyperspace jump](docs/gif/jump.gif)

> Warpchy is an independent, open-source project. It is **not affiliated with, endorsed by or connected
> to any film, television series, studio or rights holder.** The shader, palettes and wallpapers are
> all original work made for this project.

## Install

You need Omarchy. Everything else (Quickshell, Hyprland, `jq`, `gum`) comes with it.

```bash
git clone https://github.com/Jmspencer41/omarchy-warpchy-theme ~/.local/share/warpchy
~/.local/share/warpchy/install.sh
```

The installer sets up the live warp, the `warpchy` command, the Warpchy Helm app, a keybinding and
autostart, applies the theme and starts the engine. **Keep that folder:** the `warpchy` command runs
from it. To update later, `git pull` and run `./install.sh` again (it is safe to repeat).

```text
./install.sh [options]
  --no-app         skip building the Warpchy Helm app
  --no-keybind     don't add a keybinding for the app
  --no-autostart   don't start the warp drive at login
  --no-apply       don't switch the desktop to the theme
  --no-start       don't start the warp drive now
  -y, --yes        install missing packages without asking
```

The app needs `base-devel cmake qt6-base qt6-declarative qt6-svg qt6-wayland` to build; the installer
offers to install what is missing (`omarchy pkg add`). Without them everything except the app works.

### What the installer touches

Nothing outside this list, and `./uninstall.sh` reverses all of it:

1. Missing build packages (asks first).
2. `~/.config/omarchy/themes/warpchy` (the theme).
3. A link to the `warpchy` command in `~/.local/bin`.
4. Warpchy Helm, built and installed under `~/.local` (shows up in the app launcher).
5. A keybinding that opens the app: `Super + Shift + W`, or `Super + Ctrl + W` / `Super + Alt + W` if
   that is taken. It never replaces an existing binding. Marked `-- warpchy-keybind` in
   `~/.config/hypr/bindings.lua` (backed up first). Change it with `warpchy keybind set "SUPER + ALT + W"`.
6. A theme-change hook, `~/.config/omarchy/hooks/theme-set.d/warpchy-keybind`.
7. One line in `~/.config/hypr/autostart.lua`, marked `-- warpchy-autostart`.

## Using it

| To do this | Do this |
| --- | --- |
| Open the settings app | the keybinding, or **Warpchy Helm** in the app launcher |
| Open the terminal menu | `warpchy` |
| Change the look | `warpchy scene warp` (`hyperspace warp wormhole stream ascent reverse drift eclipse`) |
| Change the colors | `warpchy drive redshift` (`hyperspace warp redshift tachyon amber verdant neon void`) |
| Fire an effect | `warpchy jump` (`pulse flash shake dropout alert`) |
| Hold full warp | `warpchy engage`, then `warpchy disengage` |
| Change one setting | `warpchy set warp 0.9` |
| Check everything | `warpchy doctor` |

The app, the menu and `warpchy set` all edit one file, `~/.config/warpchy/config.json`, and the engine
reloads it the moment it changes. There is no apply button.

![Warpchy Helm: scenes](docs/app/scene.png)

## Scenes and drives

A **scene** is a bundle of settings (direction of travel, tunnel, nebula, lens). A **drive** is a
palette: it recolors the stars and clouds *and* the whole Omarchy theme (bar, borders, terminals,
apps). They combine freely.

| Hyperspace | Warp | Tachyon | Redshift |
| :---: | :---: | :---: | :---: |
| ![](docs/gallery/drive-hyperspace.jpg) | ![](docs/gallery/drive-warp.jpg) | ![](docs/gallery/drive-tachyon.jpg) | ![](docs/gallery/drive-redshift.jpg) |
| **Amber** | **Verdant** | **Neon** | **Void** |
| ![](docs/gallery/drive-amber.jpg) | ![](docs/gallery/drive-verdant.jpg) | ![](docs/gallery/drive-neon.jpg) | ![](docs/gallery/drive-void.jpg) |

![Cycling through the drives](docs/gif/drives.gif)

The seven scenes, all in one drive:

| Hyperspace | Warp | Wormhole | Stream |
| :---: | :---: | :---: | :---: |
| ![](docs/gallery/scene-hyperspace.jpg) | ![](docs/gallery/scene-warp.jpg) | ![](docs/gallery/scene-wormhole.jpg) | ![](docs/gallery/scene-stream.jpg) |
| Ascent | Reverse | Drift | Eclipse |
| ![](docs/gallery/scene-ascent.jpg) | ![](docs/gallery/scene-reverse.jpg) | ![](docs/gallery/scene-drift.jpg) | ![](docs/gallery/scene-eclipse.jpg) |

![Cycling through the scenes](docs/gif/scenes.gif)

Every setting is yours to change. A few looks made only with sliders:

| Tunnel and twist | Dense, long streaks | Sparse, big and bright | Scanlines, grain, aberration |
| :---: | :---: | :---: | :---: |
| ![](docs/gallery/tweak-tunnel-twist.jpg) | ![](docs/gallery/tweak-dense-long.jpg) | ![](docs/gallery/tweak-sparse-bright.jpg) | ![](docs/gallery/tweak-crt.jpg) |
| Nebula, flare, core | Off-center | Camera roll | Warp readout |
| ![](docs/gallery/tweak-nebula-flare.jpg) | ![](docs/gallery/tweak-offcenter.jpg) | ![](docs/gallery/tweak-roll.jpg) | ![](docs/gallery/tweak-readout.jpg) |

The tunnel and the stars are separate, and the center can be left empty. A fast wormhole over slow stars,
the tunnel alone, a big glowing ring:

| Fast tunnel, slow stars | Tunnel only | Big ring |
| :---: | :---: | :---: |
| ![](docs/gallery/tweak-fast-wormhole-slow-stars.jpg) | ![](docs/gallery/tweak-tunnel-only.jpg) | ![](docs/gallery/tweak-big-ring.jpg) |

The effects the triggers fire (jump, drop-out, red alert, flash):

![Effects](docs/gif/effects.gif)

The randomizer (see Random below), six rolls in a row:

![Randomizer](docs/gif/random.gif)

![Drives in the app](docs/app/drives.png)

## Triggers: make events do things

Every event can fire any effect, or nothing. Set them in the app's **Triggers** page or from the terminal:

```bash
warpchy on workspace jump      # switching workspace makes a hyperspace jump
warpchy on notify pulse        # a notification sends a pulse of speed
warpchy on window flash        # a new window flashes the screen
warpchy on unlock jump         # unlocking jumps
warpchy on power alert         # plugging or unplugging raises a red alert
```

| Effect | What it does |
| --- | --- |
| `pulse` | warp spikes briefly |
| `flash` | a white flash |
| `jump` | stars collapse to points, then everything rushes back with a flash and a shake |
| `shake` | camera shake |
| `dropout` | drops out of warp for a few seconds, then re-engages |
| `alert` | three slow red pulses |

Events: `notify`, `workspace`, `window`, `unlock`, `power`. `warpchy set effectStrength 1.5` scales them.

![Triggers in the app](docs/app/triggers.png)

<details><summary>More pages of the app</summary>

![Look](docs/app/look.png)
![Random and profiles](docs/app/random.png)
![Reactions](docs/app/reactions.png)
![Performance](docs/app/performance.png)
![Engine](docs/app/engine.png)

</details>

The app takes its colors from the active Omarchy theme, so a drive recolors it too:

| Amber | Neon | Verdant |
| :---: | :---: | :---: |
| ![](docs/app/theme-amber.png) | ![](docs/app/theme-neon.png) | ![](docs/app/theme-verdant.png) |

## Reactions: let the machine steer

Continuous reactions, each off or on, each with a strength:

- **CPU load** and **network traffic** raise the warp level.
- **Low battery** turns on a pulsing red alert below a threshold you set.
- **Idle** goes to full warp after you have been away.
- **Cinematic mode** drops out of warp (or jumps) every so often.
- **Night shift** tints the stars amber in the evening.

## Features

- **Live shader, not a video:** no loop, every setting applies instantly. Stars have depth layers and
  perspective, streak length follows warp, and an energy tunnel, a core of light, lens flare, nebula
  clouds, chromatic aberration, vignette, scanlines and film grain are each a slider.
- **Direction of travel:** toward you, away, left, right, up, down. Move the vanishing point anywhere.
- **Warp readout:** an optional `WARP 7.4` in the corner.
- **Terminal screensaver:** after you have been idle, the warp opens fullscreen in a terminal on every
  monitor. Any key or mouse movement closes it. `warpchy screensaver on 10` (minutes). Omarchy has its
  own screensaver that starts first; turn it off with `omarchy toggle screensaver`.
- **Run it in any terminal:** `warpchy term` (`q` quits).
- **Profiles:** save a look, load it later, or shuffle saved looks every few minutes.
- **Several monitors**, each sized to its own resolution. A fullscreen window pauses only the monitor
  it covers, and the lock screen pauses all of them.

## Commands

| Command | What it does |
| --- | --- |
| `warpchy` | Interactive menu |
| `warpchy start` / `stop` / `restart` / `status` | Control the engine |
| `warpchy scene <name>` / `drive <name>` / `list [scenes\|drives]` | Look and colors |
| `warpchy jump` `pulse` `flash` `shake` `dropout` `alert` | Fire an effect now |
| `warpchy engage` / `disengage` | Hold full warp |
| `warpchy on <event> <effect>` | What an event does |
| `warpchy set <key> <value>` / `get` / `unset` / `show` | Edit any setting |
| `warpchy lens off\|mild\|full` | Aberration, vignette, scanlines, grain |
| `warpchy term` | The warp in this terminal |
| `warpchy screensaver on [min]\|off\|start\|stop\|status` | Terminal screensaver |
| `warpchy profile save\|load\|delete\|list <name>` / `profile shuffle <min\|off>` | Saved looks |
| `warpchy autostart [on\|off]` / `keybind [on\|off\|set "<keys>"]` | Login and shortcut |
| `warpchy follow [on\|off]` | Run the engine and the key only while the Warpchy theme is active (default: on) |
| `warpchy random [--variance 0..1] [--lock groups] [--undo]` | Re-roll the look (see Random below) |
| `warpchy doctor` / `version` | Check the install |

## Settings

Stored in `~/.config/warpchy/config.json`; any key works with `warpchy set <key> <value>`.

| Key | Meaning | Default |
| --- | --- | --- |
| `warp` `speed` | Baseline warp (0 = drifting points, 1 = full warp), star speed | 0.85, 1 |
| `flow` | `out` `in` `left` `right` `up` `down` | `out` |
| `centerX` `centerY` | Vanishing point, 0 to 1 | 0.5, 0.5 |
| `density` `layers` `streak` `size` | Star count, depth layers (1-5), streak length, star size | 0.6, 4, 1, 1 |
| `glow` `core` `flare` | Halo, light at the vanishing point, anamorphic flare | 0.6, 1, 0.3 |
| `tunnel` `twist` | Energy tunnel strength, and its swirl (negative reverses) | 0.15, 0 |
| `tunnelSpeed` `tunnelBright` `stars` | The tunnel's own speed and brightness, apart from the stars; star brightness (0 leaves only the tunnel) | 1, 1, 1 |
| `hole` `ringGlow` `ringWidth` | An empty center with a glowing ring: radius (0 = off), ring brightness, ring softness | 0, 1, 0.08 |
| `randomVariance` `randomLock` `randomEvery` | Randomizer: how wild (0 to 1), groups to keep, schedule | 0.6, none, `off` |
| `nebula` `roll` `rumble` | Clouds, camera roll, camera shake at warp | 0.25, 0, 0.1 |
| `aberration` `vignette` `scanlines` `grain` | Lens | 0.2, 0.3, 0, 0 |
| `hud` | Warp readout | `false` |
| `color` `accentA` `accentB` `accentPct` | Star color, accent colors, share of accent stars | per drive, 0.08 |
| `nebulaA` `nebulaB` `alertColor` | Cloud colors, alert color | per drive |
| `onNotify` `onWorkspace` `onWindow` `onUnlock` `onPower` | `off pulse flash jump shake dropout alert` | `pulse` `pulse` `off` `off` `off` |
| `effectStrength` `dropoutHold` | Effect scale, seconds a drop-out lasts | 1, 6 |
| `reactCpu` `cpuGain` | CPU reaction and strength | `false`, 1 |
| `reactNet` `netGain` | Network reaction and strength | `false`, 1 |
| `reactBattery` `batteryLow` | Red alert when discharging below this percent | `true`, 20 |
| `reactIdle` `idleAfter` | Full warp after this many seconds idle | `false`, 120 |
| `cycle` `cycleEvery` `cycleEffect` | Cinematic mode | `false`, 90, `dropout` |
| `nightShift` `nightColor` | Amber tint in the evening | `false`, `ffb86b` |
| `screensaver` `screensaverAfter` | Terminal screensaver, seconds idle (min 30) | off, 300 |
| `screensaverRespectInhibitors` | Don't start while something (a video, a call) inhibits idle | `true` |
| `fps` | Frame cap, 0 matches the display | 0 |
| `saveOnBattery` | While unplugged, draw at 30 fps and a lighter render | `true` |
| `resolution` | Render scale, `1`, `0.75` or `0.5` | `1` |
| `pauseFullscreen` `pauseLocked` | Pause when covered by a fullscreen window / the lock screen | `true` |

## Troubleshooting

**Run `warpchy doctor` first.**

- **Only a still image, no motion.** The engine isn't running: `warpchy start`. At every login: `warpchy autostart on`.
- **The key does nothing.** `warpchy keybind` shows which key was chosen; change it with
  `warpchy keybind set "SUPER + ALT + W"`. Check `hyprctl configerrors`.
- **The app didn't build.** Install the Qt packages listed above and run `./install.sh` again.
- **It stops while a video plays.** That is the fullscreen pause, per monitor. Turn it off with
  `warpchy set pauseFullscreen false`.
- **Too heavy.** `warpchy set layers 2`, `warpchy set aberration 0`, or `warpchy set fps 30`.
- **Workspace or window triggers do nothing.** They need Hyprland's event socket, which Quickshell
  reads itself; make sure you are running inside Hyprland, then `warpchy restart`.

## Random

`warpchy random` (or **Randomize now** in Warpchy Helm, on the *Random & profiles* page) rolls a new look:
scene, palette, stars, tunnel, lens and motion. Reactions, triggers and performance are never touched.

- **How wild** (`--variance 0..1`): low keeps the scene and nudges each slider a little; high changes
  the scene and palette and throws the sliders anywhere (within sensible limits, so it never goes black).
- **Keep these as they are** (`--lock colors,scene,stars,tunnel,lens,motion,ring`): groups to leave alone.
- **Undo** (`warpchy random --undo`) goes back one step.
- **Change the look by itself**: `warpchy set randomEvery login|daily|weekly|monthly`. While the engine
  runs, a new palette and look are picked on that schedule (a notification tells you). It never switches
  your Omarchy theme away from another theme: if Warpchy is not the active theme, only the wallpaper changes.

## Switching themes

Warpchy runs only while the Warpchy theme is active. Switch to another theme and the engine stops and
the Helm key is released; switch back and both return. A theme-change hook (`warpchy-keybind`, installed
by `install.sh`) does it. If you want the warp to keep running under other themes: `warpchy follow off`.

## Uninstall

```bash
cd ~/.local/share/warpchy && ./uninstall.sh
```

Settings in `~/.config/warpchy` are kept; add `--purge` to delete them and the theme folder too.
Switch your desktop to another theme first (`omarchy theme set <name>`).

## How it works

- `engine/` is a [Quickshell](https://quickshell.org) layer-shell window per monitor. `warp.frag`
  (compiled to `warp.frag.qsb`) is one procedural shader: stars are streaks in perspective with soft
  capsule ends, plus the tunnel, core, nebula and lens. `WarpField.qml` wraps it; `shell.qml` adds the
  sensors, triggers and effects and exposes them over Quickshell IPC (`warpchy jump` is
  `qs ipc call warpchy jump`). CPU, network and battery are read straight from `/proc` and `/sys`
  (only the ones a setting uses), fullscreen windows are looked up when Hyprland reports a change, and
  the lock state is asked for every couple of seconds. No helper process runs each second.
- `bin/warpchy` is the command and menu (bash, `jq`, `gum`); `bin/warpchy-term` is the terminal renderer.
- `app/` is Warpchy Helm (C++ and Qt Quick, CMake, QtTest: `tests/cli.sh` for the command, `app/build/warpchy-helm_tests` for the app`). Its live preview runs the
  same `WarpField.qml` and shader, which CMake copies from `engine/`.
- `scenes/` and `drives/` hold the bundles; `tools/gen-drives.py` generates every drive's Omarchy
  palette (`.toml`) and engine colors (`.json`) from a few key colors, and `tools/render-backgrounds.sh`
  renders the fallback wallpapers with the real shader.

Rebuild the shader after editing it:

```bash
/usr/lib/qt6/bin/qsb --qt6 -o engine/warp.frag.qsb engine/warp.frag
```

Contributions are welcome: bug reports, pull requests, scenes, drives, translations (the app's strings
are in `app/src/i18n/en.json`).

## License

[MIT](LICENSE). See [NOTICE](NOTICE) for the credit to the Omarchy app templates the app started from.
