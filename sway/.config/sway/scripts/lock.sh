#!/usr/bin/env bash
# Lock the screen with hyprlock (layout in ~/.config/sway/hyprlock.conf).
# hyprlock stays in the foreground until unlocked, so run it in the background and
# return once the lock is up: swayidle's before-sleep waits for this script, and the
# machine shouldn't sleep before the screen is locked (or stay awake until unlock).
#
# Blurred right wallpaper was made with:
#   magick evening_right.png -resize 25% -blur 0x10 -resize 3840x2160! evening_right_blur.png
pgrep -x hyprlock >/dev/null && exit 0
hyprlock -q -c ~/.config/sway/hyprlock.conf &
sleep 1   # give it a moment to put the lock surfaces up
