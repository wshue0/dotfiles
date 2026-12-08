#!/usr/bin/env python3
"""Unfocused windows at 80% opacity, focused at 100% (picom: inactive-opacity = 0.8).

Works on plain sway and SwayFX. Started from ~/.config/sway/config with exec_always;
a running copy is replaced on reload.
"""
import os
import signal
import sys

import i3ipc

INACTIVE = float(sys.argv[1]) if len(sys.argv) > 1 else 0.8
PIDFILE = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "sway-inactive-opacity.pid")


def replace_running_copy():
    try:
        with open(PIDFILE) as f:
            os.kill(int(f.read().strip()), signal.SIGTERM)
    except (OSError, ValueError):
        pass
    with open(PIDFILE, "w") as f:
        f.write(str(os.getpid()))


def apply(ipc):
    for win in ipc.get_tree().leaves():
        win.command(f"opacity {1.0 if win.focused else INACTIVE}")


def on_focus(ipc, event):
    focused = event.container
    for win in ipc.get_tree().leaves():
        win.command(f"opacity {1.0 if win.id == focused.id else INACTIVE}")


def restore_and_exit(ipc):
    for win in ipc.get_tree().leaves():
        win.command("opacity 1")
    sys.exit(0)


if __name__ == "__main__":
    replace_running_copy()
    ipc = i3ipc.Connection()
    for sig in (signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, lambda *_: restore_and_exit(ipc))
    apply(ipc)
    ipc.on(i3ipc.Event.WINDOW_FOCUS, on_focus)
    ipc.main()
