# Changelog

## 1.0.0 (first release)
- Live warp-drive wallpaper: perspective star streaks, energy tunnel, core light, lens flare, nebula, chromatic aberration, vignette, scanlines and grain, drawn on the GPU.
- 7 scenes (hyperspace, warp, wormhole, stream, ascent, reverse, drift) and 8 drives (hyperspace, warp, redshift, tachyon, amber, verdant, neon, void). A drive recolors the whole Omarchy theme.
- Effects (jump, pulse, flash, shake, dropout, alert, engage, disengage), each assignable to a trigger: notification, workspace switch, window open, unlock, power plug and unplug.
- Reactions: CPU load, network traffic, low battery, idle, cinematic mode, night shift.
- `warpchy` command line tool and the Warpchy Helm settings app (`Super + Alt + W`), plus a terminal renderer and screensaver.
- The engine and the app key run only while the Warpchy theme is active (`warpchy follow`).
- Battery saver: 30 fps and a lighter render while unplugged (`saveOnBattery`), and a render scale setting.
- Sensing is event driven: CPU, network and battery are read straight from `/proc` and `/sys`, so the engine starts no helper process each second and unplugging is instant.
- `warpchy random`, `warpchy doctor`, profiles, and 83 command line tests and 23 app tests.
- The tunnel (wormhole ring) has its own speed and brightness, apart from the stars (`tunnelSpeed`, `tunnelBright`, `stars`), so it can race while the stars drift or vanish.
- An empty center with a glowing ring for any scene (`hole`, `ringGlow`, `ringWidth`), and an Eclipse scene.
- Randomizer: `warpchy random`, with variance, locked groups, undo and a daily / weekly / monthly / login schedule, and a Random panel in Warpchy Helm.
- Much lighter on the GPU: chromatic aberration no longer draws the whole scene three times, and unplugging is noticed instantly through UPower.
