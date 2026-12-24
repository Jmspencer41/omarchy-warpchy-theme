#!/bin/bash
# Removes everything install.sh added: the engine, command, app, keybinding and autostart line.
# Your settings and profiles (~/.config/warpchy) are kept unless you pass --purge, which also
# deletes them and the theme folder.
#   ./uninstall.sh [--purge]
ROOT="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CLI="$ROOT/bin/warpchy"; THEME_DIR="$HOME/.config/omarchy/themes/warpchy"
"$CLI" screensaver stop >/dev/null 2>&1; "$CLI" stop >/dev/null 2>&1
"$CLI" keybind off >/dev/null 2>&1; "$CLI" autostart off >/dev/null 2>&1
rm -f "$HOME/.config/omarchy/hooks/theme-set.d/warpchy-keybind" "$HOME/.local/bin/warpchy" "$HOME/.local/bin/warpchy-helm" \
      "$HOME/.local/share/applications/warpchy-helm.desktop" \
      "$HOME/.local/share/icons/hicolor/scalable/apps/warpchy-helm.svg" \
      "$HOME/.local/share/licenses/warpchy-helm/LICENSE"
rmdir "$HOME/.local/share/licenses/warpchy-helm" 2>/dev/null
echo "Removed the command, app, keybinding, autostart and hook."
if [[ ${1:-} == --purge ]]; then
  rm -rf "$HOME/.config/warpchy"
  if [[ $(omarchy theme current 2>/dev/null) == "Warpchy" ]]; then
    echo "Your desktop still uses the Warpchy theme. Switch first (omarchy theme set <name>), then delete $THEME_DIR."
  else rm -rf "$THEME_DIR"; echo "Deleted settings and the theme folder."; fi
else
  echo "Settings kept in ~/.config/warpchy. Switch themes with 'omarchy theme set <name>', then delete $THEME_DIR to finish."
fi
