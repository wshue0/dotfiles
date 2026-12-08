#!/usr/bin/env bash
# Volume for waybar: same pulseaudio-control command + nicknames as polybar.
# pulseaudio-control wraps the muted state in polybar color tags (%{F#...}...%{F-}) even
# with --color-muted "", so strip them and emit JSON with class "muted" for the CSS instead.
pulseaudio-control --icons-volume " , " --icon-muted " " --node-nicknames-from "device.description" --node-nickname "alsa_output.pci-0000_0a_00.4.analog-stereo:Headphones" --node-nickname "monitor_stereo:Speakers" --node-nickname "monitor_left:Left Monitor" listen | while IFS= read -r line; do
  class=""
  [[ $line == *'%{F'* ]] && class="muted"
  text=$(sed 's/%{[^}]*}//g' <<<"$line")
  jq -cn --arg t "$text" --arg c "$class" '{text: $t, class: $c}'
done
