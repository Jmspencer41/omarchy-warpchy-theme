#!/bin/bash
# Renders the theme's fallback wallpapers (backgrounds/N-<drive>.jpg) with the engine's own shader.
# `omarchy agent look app` captures a 1280x720 window, which is scaled up to 1920x1080 here. These
# stills only show until the live engine runs, so that is plenty.
#   tools/render-backgrounds.sh        (needs a Hyprland session)
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"; TMP=$(mktemp -d)
declare -A SCENE=([hyperspace]=hyperspace [warp]=warp [redshift]=reverse [tachyon]=wormhole [amber]=stream [verdant]=warp [neon]=hyperspace [void]=drift)
i=0
for d in hyperspace warp redshift tachyon amber verdant neon void; do
  i=$((i+1))
  cfg=$(jq -c --slurpfile s "$ROOT/scenes/${SCENE[$d]}.json" --slurpfile d "$ROOT/drives/$d.json" -n '$s[0]*$d[0]|.w=.warp')
  ( omarchy agent look app --after 3 --size 1280x720 --out "$TMP/$d.png" -- qml6 "$ROOT/tools/harness.qml" "$cfg" >/dev/null 2>&1
    ffmpeg -loglevel error -y -i "$TMP/$d.png" -vf "scale=1920:1080:flags=lanczos,unsharp=5:5:0.6" -q:v 2 "$ROOT/backgrounds/$i-$d.jpg" ) &
  (( i % 3 == 0 )) && wait
done; wait; rm -rf "$TMP"; echo "rendered $i backgrounds"
