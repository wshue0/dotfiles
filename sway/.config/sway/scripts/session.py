#!/usr/bin/env python3
"""Sway session save/restore (replacement for i3-resurrect, which needs i3's swallow layouts).

  session.py save              remember every window's workspace / floating / scratchpad state
  session.py restore [secs] [app ...]
                               watch for new windows for <secs> (default 90) and put each one
                               back where a saved window with the same app (+ title) was.
                               With app names (case-insensitive), only those apps are placed,
                               so terminals you open meanwhile are left alone.

  session.py restore-terminals [secs]
                               reopen the saved kitty windows: each one starts in its saved
                               directory (and reruns its program if it was one of RERUN, e.g.
                               nvim or htop) and goes back to its workspace / floating spot.

Sway can't pre-build placeholder layouts, so splits within a workspace aren't reproduced,
but every window returns to its workspace, scratchpad or floating position. Apps are
launched separately (see session-restore.sh); this only places them.
"""
import json
import os
import sys
import threading
import time

import shlex
import subprocess

import i3ipc

STATE = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")),
                     "sway-session", "session.json")


# Foreground programs reopened in a restored terminal; anything else (ssh, claude, builds...)
# just gets a shell in the same directory.
RERUN = {"nvim", "vim", "htop", "btop", "top", "less", "man", "yazi", "ranger", "lazygit"}
SHELL = os.environ.get("SHELL", "/bin/zsh")


def terminal_state(kitty_pid):
    """(cwd, argv-to-rerun or None) of the shell inside one kitty window, read from /proc."""
    try:
        kids = subprocess.run(["pgrep", "-P", str(kitty_pid)], capture_output=True, text=True).stdout.split()
        for kid in kids:
            with open(f"/proc/{kid}/comm") as f:
                if f.read().strip() != os.path.basename(SHELL):
                    continue        # kitty's own helpers (kitten)
            cwd = os.readlink(f"/proc/{kid}/cwd")
            with open(f"/proc/{kid}/stat") as f:
                tpgid = int(f.read().rsplit(")", 1)[1].split()[5])   # foreground process group
            cmd = None
            if tpgid > 0 and tpgid != int(kid):
                with open(f"/proc/{tpgid}/cmdline", "rb") as f:
                    argv = [a.decode(errors="replace") for a in f.read().split(b"\0") if a]
                if argv and os.path.basename(argv[0]) in RERUN:
                    cmd = argv
            return cwd, cmd
    except (OSError, ValueError, IndexError):
        pass
    return None, None


def app_of(con):
    return con.app_id or (con.window_class or "")


def save():
    ipc = i3ipc.Connection()
    tree = ipc.get_tree()
    windows = []
    # i3ipc's workspaces() hides __i3_scratch, so walk the tree for every workspace
    all_ws = [c for c in tree if c.type == "workspace"]
    for ws in all_ws:
        scratch = ws.name == "__i3_scratch"
        for con in ws.leaves() + [c for c in ws.floating_nodes if not c.nodes]:
            if not (con.pid or con.app_id or con.window_class):
                continue
            extra = {}
            if con.app_id == "kitty" and con.pid:     # widgets/opener use other app_ids
                extra["cwd"], extra["cmd"] = terminal_state(con.pid)
            windows.append({
                **extra,
                "app": app_of(con),
                "title": con.name or "",
                "workspace": None if scratch else ws.name,
                "scratchpad": scratch,
                "floating": con.type == "floating_con",
                "rect": {"x": con.rect.x, "y": con.rect.y,
                         "width": con.rect.width, "height": con.rect.height},
            })
    # leaves() can list floating windows twice; drop exact duplicates
    seen, unique = set(), []
    for w in windows:
        key = json.dumps(w, sort_keys=True)
        if key not in seen:
            seen.add(key)
            unique.append(w)
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w") as f:
        json.dump({"saved": time.strftime("%Y-%m-%d %H:%M:%S"), "windows": unique}, f, indent=2)
    print(f"saved {len(unique)} windows to {STATE}")


def restore_terminals(timeout):
    try:
        with open(STATE) as f:
            saved = [w for w in json.load(f)["windows"] if w["app"] == "kitty"]
    except (OSError, ValueError, KeyError):
        return
    ipc = i3ipc.Connection()
    procs = []
    for w in saved:
        cwd = w.get("cwd") if w.get("cwd") and os.path.isdir(w["cwd"]) else os.path.expanduser("~")
        argv = ["kitty", "--directory", cwd]
        if w.get("cmd"):
            argv += [SHELL, "-ic", f"{shlex.join(w['cmd'])}; exec {shlex.quote(SHELL)}"]
        procs.append((subprocess.Popen(argv, start_new_session=True, stdout=subprocess.DEVNULL,
                                       stderr=subprocess.DEVNULL, cwd=cwd), w))
    # each `kitty` is its own process, so match windows by pid and place them
    deadline = time.time() + timeout
    while procs and time.time() < deadline:
        cons = {c.pid: c for c in ipc.get_tree().leaves() if c.pid}
        for proc, w in list(procs):
            con = cons.get(proc.pid)
            if not con:
                continue
            if w["scratchpad"]:
                cmds = ["move scratchpad"]
            else:
                cmds = [f'move container to workspace "{w["workspace"]}"']
                if w["floating"]:
                    r = w["rect"]
                    cmds += ["floating enable", f'resize set {r["width"]} px {r["height"]} px',
                             f'move position {r["x"]} px {r["y"]} px']
            ipc.command(f"[con_id={con.id}] " + ", ".join(cmds))
            procs.remove((proc, w))
        time.sleep(0.3)
    print(f"terminals: {len(saved) - len(procs)} restored, {len(procs)} not seen")


def restore(timeout, apps=None):
    try:
        with open(STATE) as f:
            saved = json.load(f)["windows"]
    except (OSError, ValueError, KeyError):
        print(f"nothing to restore ({STATE} missing or unreadable)")
        return
    if apps:
        wanted = {a.lower() for a in apps}
        saved = [w for w in saved if w["app"].lower() in wanted]
    pending = list(saved)          # saved entries not yet matched
    placed = set()                 # con ids already placed
    lock = threading.Lock()
    ipc = i3ipc.Connection()

    def place(con, entry):
        cmds = []
        if entry["scratchpad"]:
            cmds.append("move scratchpad")
        else:
            cmds.append(f'move container to workspace "{entry["workspace"]}"')
            if entry["floating"]:
                r = entry["rect"]
                cmds += ["floating enable",
                         f'resize set {r["width"]} px {r["height"]} px',
                         f'move position {r["x"]} px {r["y"]} px']
        ipc.command(f'[con_id={con.id}] ' + ", ".join(cmds))

    def try_match(con, title_only):
        app, title = app_of(con), con.name or ""
        with lock:
            if con.id in placed:
                return
            same_app = [e for e in pending if e["app"].lower() == app.lower()]
            exact = [e for e in same_app if e["title"] == title]
            # exact title first; apps saved only once (Spotify, Caprine) match on app alone
            entry = exact[0] if exact else (same_app[0] if (len(same_app) == 1 and not title_only) else None)
            if entry is None:
                return
            pending.remove(entry)
            placed.add(con.id)
        place(con, entry)

    def on_new(_, e):
        try_match(e.container, title_only=False)

    def on_title(_, e):
        try_match(e.container, title_only=True)

    ipc.on(i3ipc.Event.WINDOW_NEW, on_new)
    ipc.on(i3ipc.Event.WINDOW_TITLE, on_title)
    # stop listening after the timeout
    threading.Timer(timeout, ipc.main_quit).start()
    ipc.main()
    print(f"restore done: {len(saved) - len(pending)} placed, {len(pending)} not seen")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "save":
        save()
    elif cmd == "restore-terminals":
        restore_terminals(float(sys.argv[2]) if len(sys.argv) > 2 else 30)
    elif cmd == "restore":
        restore(float(sys.argv[2]) if len(sys.argv) > 2 else 90, sys.argv[3:])
    else:
        sys.exit(__doc__)
