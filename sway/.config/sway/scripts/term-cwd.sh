#!/usr/bin/env bash
# Open kitty in the focused terminal's working directory (replaces X11-only xcwd).
# kitty's first children are `kitten` helpers, so pick the first non-kitten child (the shell).
pid=$(swaymsg -t get_tree | jq '.. | select(.focused? == true) | .pid')
dir=$HOME
if [[ -n $pid && $pid != null ]]; then
  child=$(ps --ppid "$pid" -o pid=,comm= | awk '$2 != "kitten" {print $1; exit}')
  dir=$(readlink "/proc/${child:-$pid}/cwd") || dir=$HOME
fi
exec kitty --directory "$dir"
