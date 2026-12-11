#!/usr/bin/env bash
# Sway version of ~/.scripts/i3_restore.sh: start the placer, then launch the apps it places,
# then reopen the saved terminals.
# Run once at Sway startup (exec in config). Windows go back to the workspace / scratchpad /
# floating spot saved by `session.py save` (power.sh and $mod+Shift+s save).
dir=$(dirname "$(readlink -f "$0")")
"$dir/session.py" restore 120 google-chrome caprine spotify &
# launch <window app_id/class regex> <process pattern> <command...>
# Skip apps that already have a window in Sway. A process with no window is a leftover
# from the previous session (Caprine/Electron can outlive Sway after logout, windowless),
# so stop it and start fresh; otherwise the app never reappears.
has_window() { swaymsg -t get_tree | jq -e --arg re "$1" \
  '[.. | select((.app_id? // .window_properties?.class? // "") | test($re; "i"))] | length > 0' >/dev/null; }
launch() {
  local win=$1 proc=$2; shift 2
  has_window "$win" && return
  if pgrep -f "$proc" >/dev/null; then
    pkill -f "$proc"
    for _ in $(seq 20); do pgrep -f "$proc" >/dev/null || break; sleep 0.25; done
  fi
  "$@" &
}
sleep 1
launch '^google-chrome$' '/opt/google/chrome/chrome' google-chrome-stable
sleep 5
launch '^caprine$' '/usr/lib/caprine/app[.]asar' caprine
sleep 3
launch '^spotify$' '/opt/spotify/spotify' spotify
sleep 2
# reopen saved kitty windows in their old directories (session.py restore-terminals)
"$dir/session.py" restore-terminals 30 &
"$dir/widgets.sh"
# start on the widgets workspace once they are placed (here, not in widgets.sh: the
# after-resume hook re-runs widgets.sh and shouldn't switch workspaces)
swaymsg -q 'workspace --no-auto-back-and-forth number 10'
