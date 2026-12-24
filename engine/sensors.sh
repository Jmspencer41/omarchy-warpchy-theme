#!/bin/bash
# Emits one JSON line per second: cpu load, network throughput, battery, and what covers the screen.
read -r _ u n s i io irq sirq _ </proc/stat; pt=$((u+n+s+i+io+irq+sirq)); pi=$((i+io))
bat=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
netbytes() { awk -F'[: ]+' 'NR>2 && $2!="lo" && $2 !~ /^(veth|docker|br-)/ {s+=$3+$11} END{printf "%d", s}' /proc/net/dev; }
pn=$(netbytes); tick=0; locked=false
while true; do
  sleep 1
  read -r _ u n s i io irq sirq _ </proc/stat; t=$((u+n+s+i+io+irq+sirq)); idle=$((i+io))
  dt=$((t-pt)); di=$((idle-pi)); cpu=0; ((dt>0)) && cpu=$(( (100*(dt-di))/dt )); pt=$t; pi=$idle
  nn=$(netbytes); net=$((nn-pn)); ((net<0)) && net=0; pn=$nn
  cap=100; st=Full
  if [[ -n $bat ]]; then cap=$(<"$bat/capacity"); st=$(<"$bat/status"); fi
  # Names of the monitors whose visible workspace has a fullscreen window, e.g. ["DP-1"].
  covered=$(jq -nc --argjson m "$(hyprctl monitors -j 2>/dev/null || echo '[]')" --argjson w "$(hyprctl workspaces -j 2>/dev/null || echo '[]')" \
    '[$m[] | .name as $n | .activeWorkspace.id as $id | select(any($w[]; .id == $id and .hasfullscreen)) | $n]' 2>/dev/null)
  covered=${covered:-[]}
  fs=false; [[ $covered != "[]" ]] && fs=true
  if (( tick++ % 2 == 0 )); then locked=$(owe status 2>/dev/null | jq -r '.locked // false'); fi
  printf '{"cpu":%s,"net":%s,"battery":%s,"status":"%s","fullscreen":%s,"covered":%s,"locked":%s}\n' "$cpu" "$net" "$cap" "$st" "$fs" "$covered" "${locked:-false}"
done
