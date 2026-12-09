#!/usr/bin/env bash
# Waybar module for hyprwhspr dictation (custom/hyprwhspr).
#   hyprwhspr.sh          stream status JSON for waybar (long-running)
#   hyprwhspr.sh record   start/stop dictation, then refresh the module now
#   hyprwhspr.sh wake     refresh the module now
# The stock module re-runs hyprwhspr-tray.sh status every second (a systemctl and two
# pactl calls each time). This checks every second only while recording, every 10 s
# otherwise, and wakes immediately on the hotkey/click through a FIFO.
tray=/usr/lib/hyprwhspr/config/hyprland/hyprwhspr-tray.sh
fifo="${XDG_RUNTIME_DIR:-/tmp}/hyprwhspr/waybar-wake"

wake() { [[ -p $fifo ]] && timeout 1 sh -c 'echo > "$1"' _ "$fifo" 2>/dev/null; true; }

case "${1:-}" in
  record) "$tray" record; sleep 0.4; wake; exit ;;
  wake) wake; exit ;;
esac

# own process group so `kill 0` only ends this script's tree (as in volume.sh)
[[ $(ps -o pgid= -p $$ | tr -d ' ') == "$$" ]] || exec setsid "$0" "$@"
trap 'trap - EXIT; kill 0' EXIT TERM HUP INT
trap '' PIPE

mkdir -p -m 700 "${fifo%/*}"
[[ -p $fifo ]] || { rm -f "$fifo"; mkfifo -m 600 "$fifo"; }
exec 3<>"$fifo"   # read-write, so writers never block and EOF never spins

while :; do
  out=$("$tray" status) || out='{"text":"󰆉","class":"error","tooltip":"hyprwhspr: status failed"}'
  printf '%s\n' "$out" || exit
  [[ $out == *'"class":"recording"'* ]] && t=1 || t=10
  read -r -t "$t" -u 3 _ || (( $? > 128 )) || exit
done
