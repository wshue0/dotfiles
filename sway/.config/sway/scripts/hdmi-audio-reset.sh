#!/usr/bin/env bash
# Run by after-resume.sh (swayidle after-resume hook, see sway/config). After a suspend, the NVIDIA HDMI audio
# device keeps streaming but the monitor stays silent: the HDMI audio link isn't set up
# again. Turning the card's profile off and back on reopens the device and fixes it.
# The monitor_left sink (pipewire package) reattaches by itself.
set -u
card=alsa_card.pci-0000_08_00.1   # NVIDIA AD107 HDMI/DP audio
sleep 2                            # let PipeWire/WirePlumber settle after wake
profile=$(pactl list cards | awk -v c="$card" '$0 ~ "Name: "c {f=1} f && /Active Profile:/ {print $3; exit}')
[[ -n $profile && $profile != off ]] || exit 0
pactl set-card-profile "$card" off
sleep 1
pactl set-card-profile "$card" "$profile"
