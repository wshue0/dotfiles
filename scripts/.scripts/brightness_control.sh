#!/usr/bin/env bash
# External monitor brightness over DDC/CI.
#   brightness_control.sh 1|0 [connector]
#     1 = brighter, 0 = dimmer, by STEP.
#     No connector (waybar on Sway, polybar on i3): all monitors are kept in sync. The new
#       level is the reference monitor's level +/- STEP, set on every monitor, so monitors
#       that drifted apart line up on the first scroll.
#     connector (DRM name like DP-2 or HDMI-A-1): change only that monitor.
STEP=15
REFERENCE=HDMI-A-1   # main monitor; falls back to the first one found
dir=$1
conn=${2:-}

# "connector bus" pairs, cached: `ddcutil detect` takes ~1s
cache="${XDG_RUNTIME_DIR:-/tmp}/ddc-buses"
if [[ ! -s $cache ]]; then
  ddcutil detect --brief 2>/dev/null | awk '
    /I2C bus:/       { bus = $3; sub(/.*i2c-/, "", bus) }
    /DRM connector:/ { c = $3; sub(/^card[0-9]+-/, "", c); print c, bus }' > "$cache"
fi
mapfile -t monitors < <([[ -n $conn ]] && awk -v c="$conn" '$1 == c' "$cache" || cat "$cache")
if [[ ${#monitors[@]} -eq 0 ]]; then
  rm -f "$cache"   # monitors re-plugged? re-detect next time
  notify-send "Brightness" "No DDC monitor${conn:+ named $conn}"; exit 1
fi

get() { ddcutil --bus "$1" --brief getvcp 10 2>/dev/null | awk '{print $4}'; }

# reference level: the named monitor, else REFERENCE, else the first monitor
ref_bus=$(printf '%s\n' "${monitors[@]}" | awk -v r="$REFERENCE" '$1 == r {print $2}')
[[ -z $ref_bus ]] && ref_bus=$(awk '{print $2; exit}' <<<"${monitors[0]}")
level=$(get "$ref_bus"); level=${level:-50}
if [[ $dir == 1 ]]; then level=$((level + STEP)); else level=$((level - STEP)); fi
((level > 100)) && level=100
((level < 0)) && level=0

for m in "${monitors[@]}"; do
  read -r _ bus <<<"$m"
  ddcutil --bus "$bus" --noverify setvcp 10 "$level" 2>/dev/null &
done
wait

names=$(printf '%s\n' "${monitors[@]}" | awk '{print $1}' | paste -sd' ')
notify-send -h string:x-dunst-stack-tag:brightness "Screen Brightness: ${level}%" "$names"
