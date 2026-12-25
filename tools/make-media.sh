#!/bin/bash
# Captures the README gallery and GIFs from the live engine on the real screen.
# Run it on an empty workspace; it restores your settings when it finishes.
#   tools/make-media.sh shots | gifs | all
set -u
ROOT="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"; G="$ROOT/docs/gallery"; V="$ROOT/docs/gif"; TMP=$(mktemp -d)
CFG="$HOME/.config/warpchy/config.json"; cp "$CFG" "$TMP/config.saved"
restore() { [[ -f $TMP/config.saved ]] && cp "$TMP/config.saved" "$CFG"; rm -rf "$TMP"; }; trap restore EXIT
export WARPCHY_NO_THEME=1
reset() { echo '{}' >"$CFG"; warpchy scene "${1:-hyperspace}" >/dev/null; warpchy drive "${2:-hyperspace}" >/dev/null; }
snap() { sleep "${3:-3.5}"; grim -t jpeg -q 90 "$TMP/shot.jpg" && ffmpeg -loglevel error -y -i "$TMP/shot.jpg" -vf scale=1600:-1:flags=lanczos -q:v 3 "$G/$1.jpg"; echo "  $1"; }

shots() {
  declare -A SC=([hyperspace]=hyperspace [warp]=warp [redshift]=reverse [tachyon]=wormhole [amber]=stream [verdant]=warp [neon]=hyperspace [void]=drift)
  for d in hyperspace warp redshift tachyon amber verdant neon void; do reset "${SC[$d]}" "$d"; snap "drive-$d"; done
  for s in hyperspace warp wormhole stream ascent reverse drift; do reset "$s" tachyon; snap "scene-$s"; done
  reset hyperspace hyperspace
  warpchy set tunnel 0.7 >/dev/null; warpchy set twist 0.6 >/dev/null; snap "tweak-tunnel-twist"
  reset hyperspace neon; warpchy set density 1 >/dev/null; warpchy set streak 2 >/dev/null; snap "tweak-dense-long"
  reset hyperspace amber; warpchy set density 0.2 >/dev/null; warpchy set size 2 >/dev/null; warpchy set glow 1.4 >/dev/null; snap "tweak-sparse-bright"
  reset warp verdant; warpchy set scanlines 0.3 >/dev/null; warpchy set grain 0.5 >/dev/null; warpchy set aberration 0.7 >/dev/null; snap "tweak-crt"
  reset hyperspace redshift; warpchy set roll 1.2 >/dev/null; snap "tweak-roll"
  reset hyperspace hyperspace; warpchy set hud true >/dev/null; snap "tweak-readout"
  reset hyperspace void; warpchy set centerX 0.3 >/dev/null; warpchy set centerY 0.4 >/dev/null; snap "tweak-offcenter"
  reset hyperspace hyperspace; warpchy set nebula 0.8 >/dev/null; warpchy set flare 0.9 >/dev/null; warpchy set core 2 >/dev/null; snap "tweak-nebula-flare"
  reset hyperspace hyperspace; warpchy set lens full >/dev/null 2>&1; warpchy lens full >/dev/null 2>&1; snap "tweak-lens"
  reset eclipse tachyon; snap "scene-eclipse"
  reset eclipse amber; warpchy set hole 0.5 >/dev/null; warpchy set ringWidth 0.18 >/dev/null; warpchy set ringGlow 2 >/dev/null; snap "tweak-big-ring"
  reset wormhole neon; warpchy set speed 0.25 >/dev/null; warpchy set tunnelSpeed 2.5 >/dev/null; warpchy set tunnelBright 1.4 >/dev/null; snap "tweak-fast-wormhole-slow-stars"
  reset wormhole verdant; warpchy set stars 0 >/dev/null; warpchy set tunnelSpeed 2 >/dev/null; snap "tweak-tunnel-only"
  reset hyperspace hyperspace; warpchy alert >/dev/null; snap "effect-alert" 1.5
  reset hyperspace hyperspace; warpchy flash >/dev/null; snap "effect-flash" 0.25
  reset hyperspace hyperspace; warpchy dropout >/dev/null; snap "effect-dropout" 2.5
  reset hyperspace hyperspace; warpchy set nightShift true >/dev/null; snap "tweak-night"
}

wallpapers() { # the theme's fallback stills (backgrounds/N-<drive>.jpg), from the live engine, bar cropped off
  declare -A SC=([hyperspace]=hyperspace [warp]=warp [redshift]=reverse [tachyon]=wormhole [amber]=hyperspace [verdant]=warp [neon]=hyperspace [void]=drift)
  local i=0; local bar=${BAR_PX:-33}
  for d in hyperspace warp redshift tachyon amber verdant neon void; do
    i=$((i+1)); reset "${SC[$d]}" "$d"; sleep 4; grim -t png "$TMP/w.png"
    ffmpeg -loglevel error -y -i "$TMP/w.png" -vf "crop=iw:ih-$bar:0:$bar,scale=1920:1080:flags=lanczos" -q:v 2 "$ROOT/backgrounds/$i-$d.jpg"; echo "  $i-$d"
  done
}

rec() { # rec <name> <seconds> <speed> <command run after 1.2 s...>
  local n=$1 secs=$2 speed=$3; shift 3
  rm -f "$TMP/r.mp4"; gpu-screen-recorder -w eDP-1 -f 30 -cursor no -c mp4 -o "$TMP/r.mp4" >/dev/null 2>&1 & local p=$!
  sleep 1.2; "$@"; local left; left=$(awk "BEGIN{print $secs-1.2}"); sleep "$left" 2>/dev/null; kill -INT $p; wait $p 2>/dev/null
  mkdir -p "$V"; [[ -n ${KEEP_RAW:-} ]] && cp "$TMP/r.mp4" "$KEEP_RAW/$n.mp4"
  # A GIF with a palette per frame (flashes and fades band badly with one shared palette).
  ffmpeg -loglevel error -y -ss 0.4 -i "$TMP/r.mp4" -vf "setpts=PTS/$speed,fps=10,scale=${GIF_W:-480}:-1:flags=area,split[a][b];[a]palettegen=max_colors=${GIF_COLORS:-40}:stats_mode=single[p];[b][p]paletteuse=dither=none:new=1" "$V/$n.gif"
  echo "  $n  gif $(du -h "$V/$n.gif" | cut -f1)"
}
seq_drives() { for d in hyperspace redshift amber verdant neon void tachyon warp; do warpchy drive $d >/dev/null; sleep 1.1; done; }
seq_scenes() { for s in hyperspace warp wormhole stream ascent reverse drift; do warpchy scene $s >/dev/null; sleep 1.4; done; }
seq_random() { for _ in 1 2 3 4 5 6; do warpchy random --variance 0.9 --quiet; sleep 1.3; done; }
seq_effects() { warpchy jump >/dev/null; sleep 2.2; warpchy dropout >/dev/null; sleep 3.2; warpchy engage >/dev/null; sleep 2; warpchy alert >/dev/null; sleep 2; warpchy flash >/dev/null; }
gifs() {
  reset hyperspace hyperspace; rec jump 5 1 warpchy jump
  reset hyperspace hyperspace; rec drives 9.5 1.5 seq_drives
  reset hyperspace tachyon; rec scenes 10.5 1.5 seq_scenes
  reset hyperspace hyperspace; rec effects 12.5 1.3 seq_effects
  reset hyperspace hyperspace; rec random 9 1.4 seq_random
}
case ${1:-all} in random) reset hyperspace hyperspace; rec random 9 1.4 seq_random ;; wallpapers) wallpapers ;; shots) shots ;; gifs) gifs ;; all) shots; gifs ;; esac
echo "done"
