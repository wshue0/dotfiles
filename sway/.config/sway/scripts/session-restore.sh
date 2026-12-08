#!/usr/bin/env bash
# Sway version of ~/.scripts/i3_restore.sh: start the placer, then launch the apps it places.
# Run once at Sway startup (exec in config). Windows go back to the workspace / scratchpad /
# floating spot saved by `session.py save` (power.sh and $mod+Shift+s save).
dir=$(dirname "$(readlink -f "$0")")
"$dir/session.py" restore 120 google-chrome caprine spotify &
# skip apps already running (e.g. still open in an i3 session during the trial:
# launching them again would just open a window over there)
launch() { pgrep -f "$1" >/dev/null || { shift; "$@" & }; }
sleep 1
launch '/opt/google/chrome/chrome' google-chrome-stable
sleep 5
launch 'electron.*[Cc]aprine|/usr/bin/caprine' caprine
sleep 3
launch '/opt/spotify/spotify' spotify
sleep 2
"$dir/widgets.sh"
