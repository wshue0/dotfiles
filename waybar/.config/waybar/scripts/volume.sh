#!/usr/bin/env bash
# Volume for waybar: same pulseaudio-control command + nicknames as polybar.
# pulseaudio-control wraps the muted state in polybar color tags (%{F#...}...%{F-}) even
# with --color-muted "", so strip them and emit JSON with class "muted" for the CSS instead.
#
# Exit with waybar: waybar runs this in its own process group, so on exit kill the group
# (the pulseaudio-control/pactl listeners would otherwise outlive it). When a session ends
# waybar just dies, which we only notice when a write fails, so re-send the last value
# once a minute (an idle heartbeat, no polling of PulseAudio).
# own process group even when run by hand, so `kill 0` only hits this script's tree
[[ $(ps -o pgid= -p $$ | tr -d ' ') == "$$" ]] || exec setsid "$0" "$@"
trap '' PIPE
trap 'trap - EXIT TERM HUP INT; kill 0' EXIT TERM HUP INT   # clear all traps first: kill 0 signals this shell too

emit() { jq -cn --arg t "$1" --arg c "$2" '{text: $t, class: $c}' || exit; }

pulseaudio-control --icons-volume " , " --icon-muted " " --node-nicknames-from "device.description" \
  --node-nickname "alsa_output.pci-0000_0a_00.4.analog-stereo:Headphones" \
  --node-nickname "monitor_left:Speakers" listen |
{
  text="" class=""
  while :; do
    if IFS= read -r -t 60 line; then
      class=""
      [[ $line == *'%{F'* ]] && class="muted"
      text=$(sed 's/%{[^}]*}//g' <<<"$line")
    elif (($? <= 128)); then
      exit   # listener ended
    fi
    emit "$text" "$class"
  done
} &
# wait only for the writer above ($! = last part of the pipeline): when it exits (waybar
# gone, or the listener ended) the EXIT trap kills the rest of the group
wait $!
