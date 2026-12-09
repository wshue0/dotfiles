#!/usr/bin/env bash
# Launch Sway with this machine's settings. Use instead of plain `sway`
# Started from a TTY, or from LightDM's "Sway" entry: /usr/share/wayland-sessions/sway.desktop
# is edited to Exec= this script and kept by NoUpgrade in /etc/pacman.conf (see CLAUDE.md).

# GTK apps at scale 1.75 looked too large vs i3 (where Xft.dpi only scaled text): shrink GTK text.
export GDK_DPI_SCALE=0.85

# Tell apps and portals this is a Sway/Wayland session.
export XDG_CURRENT_DESKTOP=sway
export XDG_SESSION_TYPE=wayland
export ELECTRON_OZONE_PLATFORM_HINT=auto

# Sway-only command overrides (e.g. rofi sizing) take precedence over /usr/bin
export PATH="$HOME/.config/sway/bin:$PATH"

# NVIDIA driver: Sway refuses to start without acknowledging it's unsupported.
exec sway --unsupported-gpu "$@"
