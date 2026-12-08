#!/usr/bin/env bash
# Sway lock screen (swaylock-effects), ported from ~/.scripts/lock.sh (i3lock-color).
# Idle: just the blurred wallpaper and the clock. swaylock-effects draws the clock inside
# the indicator, so the indicator is always on but fully transparent; typing flashes key
# segments, and the circle only fills while verifying (pink) or on a wrong password (red).
taps=FFFFFF   # keypress segments, clock text
circ=F5C2E7   # verifying
wrong=F28FAD  # wrong password / backspace
dark=1E1D2F
none=00000000

exec swaylock -f \
  -i ~/.wallpapers/wallpaper_blur.png --scaling fill \
  --clock --indicator --timestr "%I:%M" --datestr "%A, %B %d" \
  --font "Iosevka Nerd Font" \
  --indicator-radius 90 --indicator-thickness 8 \
  --inside-color "$none" --ring-color "$none" --line-color "$none" --separator-color "$none" \
  --inside-clear-color "$none" --ring-clear-color "$none" --line-clear-color "$none" \
  --inside-ver-color "$circ" --ring-ver-color "$circ" --line-ver-color "$none" \
  --inside-wrong-color "$wrong" --ring-wrong-color "$wrong" --line-wrong-color "$none" \
  --key-hl-color "$taps" --bs-hl-color "$wrong" \
  --text-color "$taps" --text-clear-color "$taps" --text-ver-color "$dark" --text-wrong-color "$taps" \
  --ignore-empty-password --fade-in 0.2
