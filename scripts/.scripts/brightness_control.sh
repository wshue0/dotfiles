#!/usr/bin/env bash
# External monitor brightness over DDC/CI.
#   brightness_control.sh 1|0 [connector]
#     1 = brighter, 0 = dimmer, by STEP.
#     connector: DRM name like DP-2 or HDMI-A-1 (waybar passes $WAYBAR_OUTPUT_NAME so each
#     bar controls its own monitor). Without it, every DDC monitor changes (polybar on i3).
STEP=15
dir=$1
conn=${2:-}
op=$([[ $dir == 1 ]] && echo + || echo -)

# "connector bus" pairs, cached: `ddcutil detect` takes ~1s
cache="${XDG_RUNTIME_DIR:-/tmp}/ddc-buses"
if [[ ! -s $cache ]]; then
  ddcutil detect --brief 2>/dev/null | awk '
    /I2C bus:/       { bus = $3; sub(/.*i2c-/, "", bus) }
    /DRM connector:/ { c = $3; sub(/^card[0-9]+-/, "", c); print c, bus }' > "$cache"
fi

msg=()
while read -r name bus; do
  [[ -n $conn && $name != "$conn" ]] && continue
  ddcutil --bus "$bus" --noverify setvcp 10 "$op" "$STEP" 2>/dev/null
  val=$(ddcutil --bus "$bus" --brief getvcp 10 2>/dev/null | awk '{print $4}')
  msg+=("$name: ${val:-?}%")
done < "$cache"

# no match (e.g. monitors re-plugged): drop the cache so the next call re-detects
[[ ${#msg[@]} -eq 0 ]] && { rm -f "$cache"; notify-send "Brightness" "No DDC monitor${conn:+ named $conn}"; exit 1; }

notify-send -h string:x-dunst-stack-tag:brightness "Screen Brightness" "$(printf '%s\n' "${msg[@]}")"
