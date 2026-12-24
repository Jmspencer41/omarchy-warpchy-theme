#!/usr/bin/env python3
"""Generates drives/<name>.toml (the Omarchy palette) and drives/<name>.json (the engine's colors)
from a handful of key colors. Edit DRIVES, run `tools/gen-drives.py`, commit the output."""
import json, os

DRIVES = {
  # name: (title, ui accent, star, accentA, accentB, nebulaA, nebulaB, alert)
  "hyperspace": ("Hyperspace", "7cc4ff", "cfe6ff", "6fa8ff", "ffd9a0", "0b1d4a", "1a0f3d", "ff3b30"),
  "warp":       ("Warp",       "29d9ff", "aef3ff", "00e5ff", "8a5cff", "031c3a", "2a0a52", "ff2d55"),
  "redshift":   ("Redshift",   "ff4455", "ffd0d0", "ff2a44", "ff7a30", "3a0508", "4a1a00", "ffe14d"),
  "tachyon":    ("Tachyon",    "c77dff", "f0d4ff", "c13cff", "ff4fd8", "1d0840", "40104a", "ff3b30"),
  "amber":      ("Amber",      "ffb938", "fff0c2", "ffc247", "ff7a2f", "2a1800", "3a0f00", "ff3b30"),
  "verdant":    ("Verdant",    "2dff9a", "d4ffe4", "19ff8c", "00d1ff", "032a1a", "05283a", "ff3b30"),
  "neon":       ("Neon",       "ff4fa8", "ffe6ff", "ff3ea5", "3ec9ff", "240a3c", "0a2a4a", "ffe14d"),
  "void":       ("Void",       "e6e6e6", "ffffff", "cfcfcf", "8f8f8f", "101010", "1a1a1a", "ff3b30"),
}

def rgb(h): return [int(h[i:i+2], 16) for i in (0, 2, 4)]
def hx(c): return "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in c)
def mix(a, b, t): return [x + (y - x) * t for x, y in zip(a, b)]
def scale(a, s): return [v * s for v in a]

def palette(accent):
    A, W = rgb(accent), [255, 255, 255]
    p = {}
    p["mode"] = '"dark"'
    p["accent"] = hx(A)
    p["selection"] = hx(scale(A, 0.24)); p["muted"] = hx(scale(A, 0.42))
    p["splash_accent"] = hx(A); p["splash_foreground"] = hx(mix(A, W, 0.72))
    p["background"] = hx(mix(scale(A, 0.04), W, 0.006))
    p["dark_background"] = hx(scale(A, 0.026)); p["darker_background"] = hx(scale(A, 0.012))
    p["lighter_background"] = hx(scale(A, 0.085))
    p["foreground"] = hx(mix(A, W, 0.45)); p["dark_foreground"] = hx(scale(mix(A, W, 0.15), 0.66))
    p["light_foreground"] = hx(mix(A, W, 0.58)); p["bright_foreground"] = hx(mix(A, W, 0.8))
    return p

ANSI = """red = "#ff1744"
yellow = "#d9ff3a"
orange = "#ff6a3d"
green = "#00ff41"
cyan = "#00ffd0"
blue = "#1e90ff"
magenta = "#ff2bd6"
brown = "#5c7a2e"

bright_red = "#ff4d6d"
bright_yellow = "#eaff70"
bright_green = "#5cff7f"
bright_cyan = "#5cffe3"
bright_blue = "#4db3ff"
bright_magenta = "#ff6be6"
"""

here = os.path.dirname(os.path.abspath(__file__)); out = os.path.join(here, "..", "drives")
for name, (title, ui, star, a, b, na, nb, alert) in DRIVES.items():
    p = palette(ui)
    lines = []
    for k in ("mode",): lines.append(f"mode = {p[k]}")
    lines += ["", f'accent = "{p["accent"]}"', f'selection = "{p["selection"]}"', f'muted = "{p["muted"]}"', "",
              f'splash_accent = "{p["splash_accent"]}"', f'splash_foreground = "{p["splash_foreground"]}"', "",
              f'background = "{p["background"]}"', f'dark_background = "{p["dark_background"]}"',
              f'darker_background = "{p["darker_background"]}"', f'lighter_background = "{p["lighter_background"]}"', "",
              f'foreground = "{p["foreground"]}"', f'dark_foreground = "{p["dark_foreground"]}"',
              f'light_foreground = "{p["light_foreground"]}"', f'bright_foreground = "{p["bright_foreground"]}"', ""]
    open(os.path.join(out, name + ".toml"), "w").write("\n".join(lines) + "\n" + ANSI)
    json.dump({"drive": name, "color": star, "accentA": a, "accentB": b, "nebulaA": na, "nebulaB": nb,
               "alertColor": alert, "uiAccent": ui, "title": title},
              open(os.path.join(out, name + ".json"), "w"), indent=2)
    open(os.path.join(out, name + ".json"), "a").write("\n")
print("wrote", len(DRIVES), "drives")
