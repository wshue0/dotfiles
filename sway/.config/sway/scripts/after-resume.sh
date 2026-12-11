#!/usr/bin/env bash
# Run by swayidle's after-resume hook (see sway/config).
dir=$(dirname "$(readlink -f "$0")")
# NVIDIA HDMI audio plays silence after a resume until the device is reopened
"$dir/hdmi-audio-reset.sh" &
# the monitors disconnect while asleep; Sway moves workspace 10 off and back, and the
# floating desktop widgets lose their size and position. Wait for both outputs, then
# re-apply widgets.sh (it only re-places widgets that are already open).
# A monitor can drop out again a second or two after waking (HDMI-A-1 does), and widgets
# placed while workspace 10 is parked on DP-2 end up on the right screen. So wait until
# both outputs have been up for 3s in a row and workspace 10 is back on HDMI-A-1.
settled() {
  [[ $(swaymsg -t get_outputs | jq '[.[] | select(.active)] | length') -ge 2 ]] &&
  [[ $(swaymsg -t get_workspaces | jq -r '.[] | select(.num == 10) | .output') == HDMI-A-1 ]]
}
ok=0
for _ in $(seq 60); do
  if settled; then ((++ok >= 3)) && break; else ok=0; fi
  sleep 1
done
"$dir/widgets.sh"
wait
