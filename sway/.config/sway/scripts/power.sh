#!/usr/bin/env bash
# Power actions for Sway (waybar power menu). Saves the window session first, like the
# i3 scripts did with i3-resurrect, so session-restore.sh can put windows back next login.
#   power.sh lock|suspend|logout|reboot|poweroff
set -u
dir=$(dirname "$(readlink -f "$0")")
save() { "$dir/session.py" save >/dev/null 2>&1 || notify-send "Session" "Couldn't save window session"; }
lock() {
  if command -v swaylock >/dev/null; then swaylock -f -i ~/.wallpapers/wallpaper_blur.png
  else notify-send "Lock" "swaylock isn't set up yet"; return 1; fi
}
case "${1:-}" in
  lock)     lock ;;
  suspend)  lock; systemctl suspend ;;
  logout)   save; swaymsg exit ;;
  reboot)   save; systemctl reboot ;;
  poweroff) save; systemctl poweroff ;;
  *) echo "usage: $0 lock|suspend|logout|reboot|poweroff" >&2; exit 2 ;;
esac
