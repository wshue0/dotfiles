#!/usr/bin/env bash
# $mod+f: fullscreen toggle, except for Chrome, which gets "maximize": it floats over its
# whole output, above the waybar strip, but stays a normal window. Sway's real fullscreen
# tells the app it is fullscreen, and Chrome then hides its tabs and toolbar; this keeps them.
# Pressing again puts the window back: tiled, or floating at its old size and position.
set -euo pipefail
BAR=36   # waybar on HDMI-A-1: height 26 + margin-bottom 10 (waybar/config.jsonc)

win=$(swaymsg -t get_tree | jq -c 'first(.. | objects | select(.focused == true and (.type == "con" or .type == "floating_con")))')
[[ -n $win ]] || { swaymsg -q fullscreen toggle; exit 0; }
id=$(jq -r .id <<<"$win")
app=$(jq -r '.app_id // .window_properties.class // ""' <<<"$win")
if [[ ! $app =~ ^(google-chrome|Google-chrome|chromium)$ ]] || [[ $(jq -r .fullscreen_mode <<<"$win") != 0 ]]; then
  swaymsg -q fullscreen toggle; exit 0
fi
mark=$(jq -r '[.marks[] | select(startswith("_max"))][0] // empty' <<<"$win")

if [[ -n $mark ]]; then
  if [[ $mark == _maxt ]]; then
    swaymsg -q "[con_id=$id] unmark $mark, floating disable"
  else   # _maxf:x:y:w:h  (was floating: restore its geometry)
    IFS=: read -r _ x y w h <<<"$mark"
    swaymsg -q "[con_id=$id] unmark $mark, resize set $w px $h px, move absolute position $x px $y px"
  fi
  exit 0
fi

out=$(swaymsg -t get_outputs | jq -c 'first(.[] | select(.focused))')
read -r ox oy ow oh name < <(jq -r '"\(.rect.x) \(.rect.y) \(.rect.width) \(.rect.height) \(.name)"' <<<"$out")
[[ $name == HDMI-A-1 ]] && oh=$((oh - BAR))

if [[ $(jq -r .type <<<"$win") == floating_con ]]; then
  read -r x y w h < <(jq -r '"\(.rect.x) \(.rect.y) \(.rect.width) \(.rect.height)"' <<<"$win")
  m="_maxf:$x:$y:$w:$h"
else
  m="_maxt"
fi
swaymsg -q "[con_id=$id] mark --add $m, floating enable, resize set $ow px $oh px, move absolute position $ox px $oy px"
