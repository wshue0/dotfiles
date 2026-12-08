#!/usr/bin/env bash
# Sway version of ~/.scripts/widgets.sh: desktop widgets on workspace 10.
# for_window rules in the config float them and send them to workspace 10; size and
# position are applied here once each window exists (a resize in for_window runs before
# kitty settles its size and gets lost). Coordinates are i3's pixel values / 1.75
# (Sway's scaled units on the 4K monitors), relative to the workspace's monitor.
declare -A place=(
  [vis]="686 400 1316 451"
  [fetch]="413 223 542 857"
  [arch]="324 324 186 803"
  [hexblock]="886 105 1246 1063"
  [star]="726 277 105 361"
  [clock]="457 229 1429 171"
  [lyrics]="571 171 1373 871"
)
running() { swaymsg -t get_tree | jq -e --arg a "$1" '[.. | select(.app_id? == $a)] | length > 0' >/dev/null; }

launch() { running "$1" || { shift; "$@" & }; }
# run a command, then keep its output on screen with the cursor hidden and no shell
# prompt (kitty --hold drops to a shell prompt after the command exits)
show() { printf '%s; printf "\\033[?25l"; exec sleep infinity' "$*"; }
launch vis      kitty --title vis --class vis vis
launch arch     kitty --title arch --class arch --override font_size=9 sh -c "$(show neofetch --logo)"
launch hexblock kitty --title hexblock --class hexblock sh -c "$(show ~/.scripts/hex-block.sh)"
launch star     kitty --title star --class star sh -c "$(show starfetch -r)"
launch clock    kitty --title clock --class clock tty-clock -t -c
launch fetch    kitty --title fetch --class fetch --override font_size=9 sh -c "$(show neofetch --stdout)"
launch lyrics   kitty --title lyrics --class lyrics --override font_size=16 sh -c "$(show sptlrx --current \"bold,#F5C2E7\")"

# wait up to 10s for each window, then size + place it
for app in "${!place[@]}"; do
  for _ in $(seq 20); do running "$app" && break; sleep 0.5; done
  read -r w h x y <<<"${place[$app]}"
  swaymsg "[app_id=\"^$app\$\"] floating enable, resize set $w px $h px, move position $x px $y px, move container to workspace 10" >/dev/null
done
