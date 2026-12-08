#!/usr/bin/env bash
# Sway lock screen (swaylock-effects), ported from ~/.scripts/lock.sh (i3lock-color).
# Same blurred wallpaper and Catppuccin colors. swaylock-effects draws the clock inside
# the ring (i3lock-color could place a large time/date separately), so the ring is bigger.
taps=FFFFFF   # keypress / verifying
circ=F5C2E7   # ring + inside
wrong=F28FAD  # wrong password
dark=1E1D2F

exec swaylock -f \
  -i ~/.wallpapers/wallpaper_blur.png --scaling fill \
  --clock --indicator --timestr "%I:%M" --datestr "%A, %B %d" \
  --font "Iosevka Nerd Font" --text-color "$dark" --text-ver-color "$dark" \
  --text-wrong-color "$taps" --text-clear-color "$dark" \
  --indicator-radius 140 --indicator-thickness 15 \
  --inside-color "$circ" --ring-color "$circ" \
  --inside-wrong-color "$wrong" --ring-wrong-color "$wrong" \
  --inside-ver-color "$taps" --ring-ver-color "$taps" \
  --inside-clear-color "$circ" --ring-clear-color "$circ" \
  --line-uses-inside --key-hl-color "$taps" --bs-hl-color "$taps" --separator-color "$taps" \
  --ignore-empty-password --fade-in 0.2
