#!/bin/bash
# Warpchy installer. Run it from a clone of the repo (or from ~/.config/omarchy/themes/warpchy after
# `omarchy theme install <repo-url>`). It sets up everything: the `warpchy` command, the Warpchy Helm
# app, a keybinding for the app, autostart, and the live warp drive itself.
#
#   ./install.sh [options]
#     --no-app         skip building the Warpchy Helm app
#     --no-keybind     don't add a keybinding for the app
#     --no-autostart   don't start the warp drive at login
#     --no-apply       don't switch the desktop to the theme
#     --no-start       don't start the warp drive now
#     -y, --yes        install missing packages without asking
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
APP=1; KEYBIND=1; AUTOSTART=1; APPLY=1; START=1; YES=0
for a in "$@"; do case $a in
  --no-app) APP=0 ;; --no-keybind) KEYBIND=0 ;; --no-autostart) AUTOSTART=0 ;; --no-apply) APPLY=0 ;;
  --no-start) START=0 ;; -y|--yes) YES=1 ;;
  -h|--help) sed -n 2,13p "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "Unknown option: $a (try --help)" >&2; exit 1 ;; esac; done

say()  { printf '\033[32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33m!!\033[0m  %s\n' "$*" >&2; }

# ---- 1. Omarchy and its tools
missing=(); for c in qs jq gum hyprctl omarchy python3; do command -v "$c" >/dev/null || missing+=("$c"); done
if ((${#missing[@]})); then
  echo "Missing: ${missing[*]}. Warpchy is made for Omarchy (it provides Quickshell, jq, gum and Hyprland)." >&2
  exit 1
fi

# ---- 2. Packages the app needs to build
app_need=()
if ((APP)); then
  for p in base-devel cmake qt6-base qt6-declarative qt6-svg qt6-wayland; do pacman -Q "$p" >/dev/null 2>&1 || app_need+=("$p"); done
fi
if ((${#app_need[@]})); then
  say "Needed packages: ${app_need[*]}"
  go=$YES
  if ((!YES)) && [[ -t 0 ]]; then read -rp "Install them now? [Y/n] " r; [[ ${r:-Y} =~ ^[Yy] ]] && go=1; fi
  if ((go)); then omarchy pkg add "${app_need[@]}" || warn "Package install failed."
  else warn "Skipping package install. Without ${app_need[*]} the app can't be built; skipping it."; APP=0; fi
fi

# ---- 3. Theme files
THEME_DIR="$HOME/.config/omarchy/themes/warpchy"
if [[ "$ROOT" == "$THEME_DIR" ]]; then
  say "Theme is already in place ($THEME_DIR)"
  # The drive switcher rewrites colors.toml here; keep that from showing up as a git change.
  [[ -d $ROOT/.git ]] && git -C "$ROOT" update-index --skip-worktree colors.toml 2>/dev/null || true
else
  say "Copying theme files to $THEME_DIR"
  mkdir -p "$THEME_DIR"
  cp -r "$ROOT/colors.toml" "$ROOT/backgrounds" "$THEME_DIR/"
  [[ -f $ROOT/preview.png ]] && cp "$ROOT/preview.png" "$THEME_DIR/"
fi

# ---- 4. The command
say "Linking the warpchy command into ~/.local/bin"
mkdir -p "$HOME/.local/bin"; ln -sf "$ROOT/bin/warpchy" "$HOME/.local/bin/warpchy"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) warn "$HOME/.local/bin is not on your PATH; add it to use the warpchy command." ;; esac
export PATH="$HOME/.local/bin:$PATH"

# ---- 5. The app
APP_OK=0
if ((APP)); then
  say "Building Warpchy Helm (takes a minute)"
  if (cd "$ROOT/app" && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release >/dev/null && cmake --build build -j"$(nproc)" >/dev/null && cmake --install build --prefix "$HOME/.local" >/dev/null); then
    say "Installed Warpchy Helm (it is in the app launcher)"; APP_OK=1
  else
    warn "The app failed to build. Everything else still works; run ./install.sh again to retry."; KEYBIND=0
  fi
fi

# ---- 6. Keybinding (bound only while the Warpchy theme is active) and autostart
hook=$(mktemp -d)/warpchy-keybind
printf '#!/bin/bash\n# Installed by Warpchy: the engine runs, and the Warpchy Helm key is bound, only while the Warpchy theme is active.\n"$HOME/.local/bin/warpchy" sync "${1:-}" >/dev/null 2>&1\nexit 0\n' >"$hook"
omarchy hook install theme-set "$hook" >/dev/null && say "Installed the theme-change hook (keeps the engine and keybinding tied to the theme)"
rm -rf "$(dirname "$hook")"
if ((KEYBIND)); then warpchy keybind on || warn "Keybinding skipped (see above). Choose one with: warpchy keybind set \"SUPER + ALT + W\""; fi
((AUTOSTART)) && warpchy autostart on

# ---- 7. Apply and start
have_drive=$([[ -s $HOME/.config/warpchy/config.json ]] && jq -r '.drive // empty' "$HOME/.config/warpchy/config.json" || true)
if [[ -z $have_drive ]]; then warpchy scene hyperspace >/dev/null; fi
if ((APPLY)); then
  say "Applying the theme"
  [[ -n $have_drive ]] || warpchy drive hyperspace >/dev/null
  omarchy theme set "Warpchy" >/dev/null
elif [[ -z $have_drive ]]; then
  WARPCHY_NO_THEME=1 warpchy drive hyperspace >/dev/null     # colors for the engine only
fi
warpchy keybind sync >/dev/null 2>&1 || true
((START)) && { say "Starting the warp drive"; warpchy start; }

key=$(warpchy keybind | sed -n 's/^Keybinding: \(.*\) opens.*/\1/p')
echo
if ((START)); then echo "Done. Warp drive engaged."; else echo "Done. Start it with: warpchy start"; fi
echo "  warpchy             settings menu in the terminal"
((APP_OK)) && echo "  warpchy-helm        the settings app${key:+  ($key)}"
if [[ -n $key ]]; then
  echo "  Keybinding: $key opens Warpchy Helm (only while the Warpchy theme is active)"
  omarchy-notification-send "Warpchy installed" "Press $key to open Warpchy Helm. It works while the Warpchy theme is active." 2>/dev/null || true
fi
echo "  warpchy jump        try a hyperspace jump"
echo "  warpchy doctor      check that everything is in place"
