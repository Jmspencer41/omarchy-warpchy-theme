#!/bin/bash
# CLI tests. Everything runs in a throwaway HOME with stub `omarchy`, `qs`, `hyprctl` and `notify-send`,
# so nothing on the real desktop is touched. Run: tests/cli.sh
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d); export HOME="$T/home"; STUB="$T/stub"; mkdir -p "$HOME/.config/hypr" "$HOME/.config/omarchy/themes/warpchy" "$HOME/.config/omarchy/hooks/theme-set.d" "$STUB"
export WAYLAND_DISPLAY=wayland-test PATH="$STUB:$PATH" STATE="$T/state"; mkdir -p "$STATE"; echo omartrix-pilled >"$STATE/theme"
cat >"$STUB/omarchy" <<'S'
#!/bin/bash
case "$1 $2" in
  "theme current") cat "$STATE/theme" ;;
  "theme set") echo "$3" | tr 'A-Z ' 'a-z-' >"$STATE/theme"; echo "$3" >>"$STATE/theme-sets" ;;
  "theme bg") echo "$*" >>"$STATE/bg" ;;
  "default terminal") echo foot ;;
  *) : ;;
esac
S
cat >"$STUB/qs" <<'S'
#!/bin/bash
# a fake Quickshell: "running" is a marker file
case "$1" in
  list) [[ -e $STATE/engine ]] && echo "Instance 1" ;;
  kill) [[ -e $STATE/engine ]] && rm -f "$STATE/engine" ;;
  -p) if [[ " $* " == *" ipc "* ]]; then echo "ipc $*" >>"$STATE/ipc"; echo '{"warp":0.5}'; else touch "$STATE/engine"; fi ;;
esac
S
printf '#!/bin/bash\nexit 0\n' >"$STUB/gum"; printf '#!/bin/bash\nexit 0\n' >"$STUB/hyprctl"; printf '#!/bin/bash\nexit 0\n' >"$STUB/notify-send"; cp "$STUB/notify-send" "$STUB/omarchy-notification-send"; chmod +x "$STUB"/*
W="$HERE/bin/warpchy"; pass=0; fail=0
ok()   { pass=$((pass+1)); printf '  ok   %s\n' "$1"; }
bad()  { fail=$((fail+1)); printf '  FAIL %s\n' "$1"; [[ -n ${2:-} ]] && printf '       %s\n' "$2"; }
t()    { # t "name" command...   (passes when the command succeeds)
  local n=$1; shift; if out=$("$@" 2>&1); then ok "$n"; else bad "$n" "$out"; fi; }
has()  { grep -qF -- "$2" <<<"$1"; }

echo "config"
$W set warp 0.7 >/dev/null;  t "set number"  test "$($W get warp)" = 0.7
$W set color ff00aa >/dev/null; t "set string" test "$($W get color)" = ff00aa
$W set hud true >/dev/null;   t "set bool"    test "$($W get hud)" = true
$W unset hud >/dev/null;      t "unset"       test -z "$($W get hud)"
t "show is json" bash -c "$W show | jq -e type >/dev/null"
echo "{ broken" >"$HOME/.config/warpchy/config.json"
co=$($W show 2>&1); t "corrupt config is moved aside" bash -c "ls $HOME/.config/warpchy/config.json.broken.* >/dev/null"
t "corrupt config is explained" has "$co" "not valid JSON"

echo "scenes and drives"
n=$($W list scenes | wc -l); t "7 or more scenes ($n)" test "$n" -ge 7
n=$($W list drives | wc -l); t "8 or more drives ($n)" test "$n" -ge 8
for s in $($W list scenes); do t "scene $s" $W scene "$s"; done
for d in $($W list drives); do WARPCHY_NO_THEME=1 $W drive "$d" >/dev/null 2>&1; t "drive $d sets its colors" test -n "$($W get color)"; done
t "unknown scene is refused" bash -c "! $W scene nonsense >/dev/null 2>&1"
t "unknown drive is refused" bash -c "! $W drive nonsense >/dev/null 2>&1"
$W random >/dev/null 2>&1; t "random works" test $? -eq 0
: >"$STATE/theme-sets"; $W drive tachyon >/dev/null 2>&1; t "drive applies the Omarchy theme" grep -q Warpchy "$STATE/theme-sets"
: >"$STATE/theme-sets"; WARPCHY_NO_THEME=1 $W drive amber >/dev/null 2>&1; t "WARPCHY_NO_THEME skips the theme" test ! -s "$STATE/theme-sets"

echo "eclipse and scene resets"
$W scene eclipse >/dev/null; t "eclipse scene has an empty center" test "$($W get hole)" != "0" -a -n "$($W get hole)"
$W set tunnelSpeed 3 >/dev/null; $W scene hyperspace >/dev/null
t "a scene puts the empty center away" test "$($W get hole)" = 0
t "a scene resets the tunnel speed" test "$($W get tunnelSpeed)" = 1

echo "random"
echo omartrix-pilled >"$STATE/theme"; : >"$STATE/theme-sets"; for _ in 1 2 3 4; do $W random --variance 1 --quiet >/dev/null 2>&1; done
t "random never switches the desktop theme from another theme" test ! -s "$STATE/theme-sets"
echo warpchy >"$STATE/theme"
$W set reactCpu true >/dev/null; $W set cpuGain 2.5 >/dev/null; $W set fps 30 >/dev/null; $W set pauseLocked false >/dev/null; $W set onNotify flash >/dev/null
$W scene hyperspace >/dev/null; WARPCHY_NO_THEME=1 $W drive neon >/dev/null
for _ in 1 2 3 4 5 6; do $W random --variance 1 --quiet >/dev/null 2>&1; done
t "random keeps reactions" test "$($W get reactCpu)/$($W get cpuGain)/$($W get onNotify)" = "true/2.5/flash"
t "random keeps performance" test "$($W get fps)/$($W get pauseLocked)" = "30/false"
t "random keeps sliders in range" bash -c "$W show | jq -e '.density>=0.4 and .density<=1 and .warp>=0.65 and .warp<=1 and .layers>=3 and .layers<=5' >/dev/null"
$W scene warp >/dev/null; WARPCHY_NO_THEME=1 $W drive amber >/dev/null; $W set density 0.7 >/dev/null
$W random --variance 1 --lock colors,scene,stars,tunnel,lens,motion --quiet >/dev/null 2>&1
t "locked groups stay put" test "$($W get scene)/$($W get drive)/$($W get density)" = "warp/amber/0.7"
$W set randomLock colors,scene >/dev/null; for _ in 1 2 3 4 5; do $W random --variance 1 --quiet >/dev/null 2>&1; done
t "locks come from the settings too" test "$($W get scene)/$($W get drive)" = "warp/amber"
$W unset randomLock >/dev/null
$W set tunnel 0.4 >/dev/null; $W random --variance 1 --quiet >/dev/null 2>&1; $W random --undo >/dev/null 2>&1
t "undo restores the last look" test "$($W get tunnel)" = 0.4
t "a bad group is refused" bash -c "! $W random --lock nonsense >/dev/null 2>&1"
$W set randomEvery off >/dev/null; $W scene hyperspace >/dev/null; $W set density 0.7 >/dev/null
$W random --scheduled >/dev/null 2>&1; t "schedule off changes nothing" test "$($W get density)" = 0.7
$W set randomEvery daily >/dev/null; rm -f "$HOME/.config/warpchy/random-last"; $W set randomVariance 1 >/dev/null
for _ in 1 2 3; do $W random --scheduled >/dev/null 2>&1; [[ $($W get density) != 0.7 ]] && break; $W set randomEvery daily >/dev/null; rm -f "$HOME/.config/warpchy/random-last"; done
t "a due schedule changes the look" test "$($W get density)" != 0.7
d1=$($W get density); $W random --scheduled >/dev/null 2>&1; t "and only once a day" test "$($W get density)" = "$d1"
$W unset randomEvery >/dev/null; $W unset randomVariance >/dev/null

echo "engine"
$W start >/dev/null; t "start"  $W status
t "running after start" test -e "$STATE/engine"
t "second start is harmless" has "$($W start)" "already running"
$W stop >/dev/null; t "stop" test ! -e "$STATE/engine"
t "stop when stopped" has "$($W stop)" "not running"
t "effects need the engine" bash -c "! $W jump >/dev/null 2>&1"
$W start >/dev/null
for e in jump pulse flash shake dropout alert engage disengage; do t "effect $e" $W $e; done
t "ipc reached the engine" grep -q "ipc call warpchy jump" "$STATE/ipc"

echo "triggers"
t "on workspace pulse" $W on workspace pulse
t "trigger stored" test "$($W get onWorkspace)" = pulse
t "bad effect refused" bash -c "! $W on workspace explode >/dev/null 2>&1"
t "bad event refused" bash -c "! $W on nothing pulse >/dev/null 2>&1"

echo "profiles"
$W set warp 0.42 >/dev/null; t "profile save" $W profile save mine
$W set warp 0.9 >/dev/null;  t "profile load" $W profile load mine; t "profile restored" test "$($W get warp)" = 0.42
t "profile list" has "$($W profile list)" mine
t "profile delete" $W profile delete mine
t "missing profile refused" bash -c "! $W profile load ghost >/dev/null 2>&1"

echo "keybinding"
B="$HOME/.config/hypr/bindings.lua"; printf 'o.bind("SUPER + RETURN", "x")\n' >"$B"
echo warpchy >"$STATE/theme"; $W keybind on >/dev/null 2>&1
t "bound while Warpchy is active" grep -q warpchy-keybind "$B"
echo omartrix-pilled >"$STATE/theme"; $W keybind sync >/dev/null 2>&1
t "unbound on another theme" bash -c "! grep -q warpchy-keybind $B"
t "user bindings untouched" grep -q 'SUPER + RETURN' "$B"
echo warpchy >"$STATE/theme"; $W keybind sync >/dev/null 2>&1
t "bound again when the theme returns" grep -q warpchy-keybind "$B"
t "exactly one binding" test "$(grep -c "^o.bind.*warpchy-keybind" "$B")" -eq 1
$W keybind off >/dev/null 2>&1; $W keybind sync >/dev/null 2>&1
t "off means never bound" bash -c "! grep -q warpchy-keybind $B"
$W keybind on >/dev/null 2>&1; t "on works again" grep -q warpchy-keybind "$B"

echo "engine follows the theme"
echo warpchy >"$STATE/theme"; $W sync >/dev/null; t "starts on the Warpchy theme" test -e "$STATE/engine"
echo omartrix-pilled >"$STATE/theme"; $W sync >/dev/null; t "stops on another theme" test ! -e "$STATE/engine"
echo warpchy >"$STATE/theme"; $W sync >/dev/null; t "starts again when it returns" test -e "$STATE/engine"
$W follow off >/dev/null; echo omartrix-pilled >"$STATE/theme"; $W sync >/dev/null; t "follow off keeps it running" test -e "$STATE/engine"
$W follow on >/dev/null; t "follow on stops it again" test ! -e "$STATE/engine"
t "boot start skipped on another theme" bash -c "$W start --boot >/dev/null; test ! -e $STATE/engine"
echo warpchy >"$STATE/theme"; $W start --boot >/dev/null; t "boot start on the Warpchy theme" test -e "$STATE/engine"
t "the theme name is accepted as an argument" bash -c "$W sync omartrix-pilled >/dev/null; test ! -e $STATE/engine"

echo "autostart"
$W autostart on >/dev/null; t "autostart line added" grep -q 'warpchy-autostart' "$HOME/.config/hypr/autostart.lua"
$W autostart on >/dev/null; t "no duplicate line" test "$(grep -c warpchy-autostart "$HOME/.config/hypr/autostart.lua")" -eq 1
t "boot flag" grep -q -- 'start --boot' "$HOME/.config/hypr/autostart.lua"
$W autostart off >/dev/null; t "autostart removed" bash -c "! grep -q warpchy-autostart $HOME/.config/hypr/autostart.lua"

echo "misc"
t "version" has "$($W version)" warpchy
t "help" has "$($W help)" "warpchy"
t "doctor runs" $W doctor
t "unknown command doesn't crash" bash -c "$W frobnicate >/dev/null 2>&1; test \$? -lt 126"
t "lens" $W lens mild
t "no shell syntax errors" bash -n "$W"
t "installer hook has no escaped ampersand" bash -c "! grep -q '\\\\&' $HERE/install.sh"
t "installer syntax" bash -n "$HERE/install.sh"
t "uninstaller syntax" bash -n "$HERE/uninstall.sh"

echo "failure paths"
$W stop >/dev/null
fo=$(WAYLAND_DISPLAY="" $W start 2>&1); t "no Wayland session is explained" has "$fo" "No Wayland session"
fo=$(PATH="$STUB:/usr/bin:/bin" ; mkdir -p "$T/nobin"; for x in bash jq cat sed grep tr ls mv mktemp date seq sleep rm cp readlink dirname basename sort head tail wc; do ln -sf "$(command -v $x)" "$T/nobin/$x"; done; PATH="$T/nobin" $W start 2>&1); t "missing Quickshell is explained" has "$fo" "Quickshell"

echo; echo "$pass passed, $fail failed"
rm -rf "$T"
exit $((fail > 0))
