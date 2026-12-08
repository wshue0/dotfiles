#!/usr/bin/env bash
# Run Sway in a window inside the current i3/X11 session for a quick trial.
# i3 grabs Alt bindings first, so the nested copy uses Super as $mod and skips startup apps.
# Close the window (or Super+Shift+E) to quit. For a real test, run `sway --unsupported-gpu` from a TTY.
set -euo pipefail
conf=$(mktemp --suffix=.sway-nested.conf)
trap 'rm -f "$conf"' EXIT
sed -E \
  -e 's/^set \$mod Mod1$/set $mod Mod4/' \
  -e '/^exec /d' \
  -e '/^output /d' \
  -e '/^workspace \$ws[0-9]+ output /d' \
  "$HOME/.config/sway/config" > "$conf"
echo 'output X11-1 scale 1.75' >> "$conf"
WLR_BACKENDS=x11 WLR_X11_OUTPUTS=1 sway --unsupported-gpu -c "$conf" "$@"
