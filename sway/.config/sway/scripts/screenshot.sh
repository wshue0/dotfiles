#!/usr/bin/env bash
# Wayland replacement for the flameshot bindings: save to ~/Pictures/Screenshots
# (same YYYY-MM-DD_HH-MM.png naming flameshot used) and copy to the clipboard.
#   screenshot.sh full     all monitors
#   screenshot.sh region   drag a box (Esc cancels)
#   screenshot.sh output   the monitor under the focused window
set -euo pipefail
dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

case "${1:-full}" in
  full)   grim "$file" ;;
  region) geom=$(slurp -d) || exit 0; grim -g "$geom" "$file" ;;
  output) out=$(swaymsg -t get_outputs | jq -r '.[] | select(.focused) | .name'); grim -o "$out" "$file" ;;
  *) echo "usage: $0 full|region|output" >&2; exit 2 ;;
esac

wl-copy --type image/png < "$file"
notify-send -i "$file" "Screenshot" "Saved and copied: ${file/#$HOME/~}"
