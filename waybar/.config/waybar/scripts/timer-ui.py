#!/usr/bin/env python3
"""Timer window for timer.sh (left-click on the waybar timer).

Usage: timer-ui.py TIMER_SH FG DIM ACCENT BG FONT [alert LENGTH FLASH]

A centered card: a big mm:ss and one button.
  idle     opens at 20:00; Up/Down ±1 min; digits type microwave-style (3 3 3 -> 03:33),
           Backspace/Delete remove the last digit; ▶ (or Enter) starts and closes the window
  running  live countdown; ⏸ pauses; Up/Down add/remove a minute; typing edits a new time,
           ▶ then restarts the timer with it (Esc drops the edit)
  paused   frozen countdown; ▶ resumes; Up/Down and typing work as when running
Esc, a click outside the card, or clicking the bar icon again closes it; the timer keeps going.
  alert    (run by timer.sh when time's up, while it beeps) the same card showing 00:00, its
           border flashing FLASH and no button; after 5 s it resets: beeping stops (timer.sh
           silence) and it becomes the idle window set to LENGTH, ▶ ready. Esc before that
           silences and closes.
Like rofi, it's a gtk-layer-shell overlay covering the focused output (transparent outside
the card) that takes the keyboard. Timer state lives in timer.sh; this only draws and calls it.
"""
import ctypes
import signal
import subprocess
import sys

TIMER, FG, DIM, ACCENT, BG, FONT = sys.argv[1:7]
ALERT = sys.argv[7:8] == ["alert"]
ALERT_LEN, FLASH = (int(sys.argv[8]), sys.argv[9]) if ALERT else (0, ACCENT)

# name the process (it would show up as plain "python3") so timer.sh can find it with pkill -x
ctypes.CDLL(None).prctl(15, b"timer-alert" if ALERT else b"timer-ui", 0, 0, 0)  # PR_SET_NAME

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell  # noqa: E402

DEFAULT = 20 * 60
MAX = 600 * 60
PLAY, PAUSE = "\U000f040a", "\U000f03e4"  # nf-md-play, nf-md-pause


def tsh(*args):
    return subprocess.run([TIMER, *map(str, args)], capture_output=True, text=True).stdout


def timer_state():
    st, left, _ = (tsh("state").split() + ["idle", "0", "0"])[:3]
    return st, int(left)


class Editor:
    """Typed or arrow-set time that isn't running yet. typed=None means set by arrows."""

    def __init__(self, secs, typed=None):
        self.secs, self.typed = secs, typed

    def digit(self, d):
        t = (self.typed or "") + str(d)
        if len(t.lstrip("0")) <= 4:
            self.typed = t.lstrip("0")
        self._sync()

    def backspace(self):
        if self.typed is None:  # 25:00 -> "2500"
            self.typed = str(self.secs // 60 * 100 + self.secs % 60).lstrip("0")
        self.typed = self.typed[:-1]
        self._sync()

    def step(self, d):
        self.secs = max(0, min(MAX, self.secs + d))
        self.typed = None

    def _sync(self):
        p = f"{int(self.typed or 0):04d}"
        self.secs = int(p[:2]) * 60 + int(p[2:])  # 99:99 while typing just means 100:39

    def digits(self):
        """(4-ish digit string mmss, how many leading digits are dim)"""
        if self.typed is None:
            return f"{self.secs // 60:02d}{self.secs % 60:02d}", 0
        return f"{int(self.typed or 0):04d}", 4 - len(self.typed)


CSS = f"""
window, #backdrop {{ background-color: transparent; }}
#card {{ background-color: {BG}; border: 2px solid alpha({ACCENT}, 0.3); border-radius: 18px; }}
#card.flash {{ border-color: {FLASH}; }}
#time {{ font-family: "{FONT}"; font-weight: bold; font-size: 56pt; }}
#action {{
  background-image: none; background-color: {ACCENT}; color: {BG};
  border: none; border-radius: 12px; box-shadow: none; text-shadow: none;
  font-family: "Iosevka Nerd Font"; font-size: 18pt; min-height: 40px;
}}
#action:hover {{ background-color: shade({ACCENT}, 1.08); }}
#action:active {{ background-color: shade({ACCENT}, 0.92); }}
"""


class TimerWindow(Gtk.Window):
    def __init__(self):
        super().__init__()
        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.EXCLUSIVE)
        GtkLayerShell.set_namespace(self, "timer")
        for edge in (GtkLayerShell.Edge.TOP, GtkLayerShell.Edge.BOTTOM,
                     GtkLayerShell.Edge.LEFT, GtkLayerShell.Edge.RIGHT):
            GtkLayerShell.set_anchor(self, edge, True)  # cover the output: outside clicks close
        GtkLayerShell.set_exclusive_zone(self, -1)
        visual = self.get_screen().get_rgba_visual()
        if visual:
            self.set_visual(visual)
        self.set_app_paintable(True)
        provider = Gtk.CssProvider()
        provider.load_from_data(CSS.encode())
        Gtk.StyleContext.add_provider_for_screen(
            self.get_screen(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        backdrop = Gtk.EventBox(name="backdrop")
        backdrop.connect("button-press-event", lambda *_: self.leave())
        card = self.card = Gtk.EventBox(name="card", halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER)
        card.connect("button-press-event", lambda *_: True)  # clicks on the card stay
        card.set_size_request(460, -1)
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=22)
        for side in ("top", "bottom", "start", "end"):
            getattr(box, f"set_margin_{side}")(30 if side in ("top", "bottom") else 28)
        self.time = Gtk.Label(name="time")
        self.action = Gtk.Button(name="action", label=PLAY, can_focus=False)
        self.action.connect("clicked", lambda *_: self.act())
        box.pack_start(self.time, False, False, 0)
        box.pack_start(self.action, False, False, 0)
        card.add(box)
        backdrop.add(card)
        self.add(backdrop)

        self.connect("key-press-event", self.on_key)
        self.connect("destroy", Gtk.main_quit)
        # clicking the bar pill again closes the window with SIGTERM (pkill -x timer-ui)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, self.leave)
        self.alert = ALERT
        if self.alert:
            self.editor = None
            self.action.set_opacity(0)  # keeps its space, so the card is the same size
            self.action.set_sensitive(False)
            self.render()
            GLib.timeout_add(500, self.flash)
            GLib.timeout_add(5000, self.reset)
            return
        st, _ = timer_state()
        self.editor = Editor(DEFAULT) if st == "idle" else None
        self.render()
        GLib.timeout_add(200, self.tick)

    # --- state -----------------------------------------------------------------------
    def tick(self):
        self.render()
        return True

    def flash(self):
        ctx = self.card.get_style_context()
        if not self.alert:
            ctx.remove_class("flash")
            return False
        (ctx.remove_class if ctx.has_class("flash") else ctx.add_class)("flash")
        return True

    def reset(self):
        """5 s after time's up: stop the alarm, become the idle window set to the same time."""
        tsh("silence")
        self.alert = False
        ctypes.CDLL(None).prctl(15, b"timer-ui", 0, 0, 0)  # now the bar's click toggles it
        self.editor = Editor(ALERT_LEN)
        self.action.set_opacity(1)
        self.action.set_sensitive(True)
        self.render()
        GLib.timeout_add(200, self.tick)
        return False

    def quit(self):
        if self.alert:
            tsh("silence")
        Gtk.main_quit()

    def commit(self):
        """Apply an edit of a running or paused timer: 00:00 cancels it (bar back to
        idle), any other time replaces the time left. Idle edits wait for ▶."""
        if self.alert or self.editor is None or timer_state()[0] not in ("running", "paused"):
            return
        tsh("cancel" if self.editor.secs == 0 else "set", self.editor.secs)

    def edited(self):
        """After a key changed the edit: a paused timer takes the new time at once, so the
        bar shows it; a running one waits for close or ▶ (half-typed times would ring)."""
        if self.editor is not None and self.editor.secs > 0 and timer_state()[0] == "paused":
            tsh("set", self.editor.secs)

    def leave(self, *_):
        """Close the window (Esc, outside click, bar click), applying any edit."""
        self.commit()
        self.quit()
        return False

    def render(self):
        if self.alert:
            self.time.set_markup(f"<span foreground='{FG}'>00</span><span foreground='{DIM}'>:</span>"
                                 f"<span foreground='{FG}'>00</span>")
            self.action.set_label(PLAY)
            return
        st, left = timer_state()
        if st == "ringing":
            Gtk.main_quit()
            return
        if st == "idle" and self.editor is None:  # cancelled from the bar meanwhile
            self.editor = Editor(DEFAULT)
        if self.editor is not None:
            digits, dim = self.editor.digits()
            icon = PLAY
        else:
            digits, dim = f"{left // 60:02d}{left % 60:02d}", 0
            icon = PAUSE if st == "running" else PLAY
        spans = []
        for i, c in enumerate(digits):
            if i == len(digits) - 2:
                spans.append(f"<span foreground='{DIM}'>:</span>")
            spans.append(f"<span foreground='{DIM if i < dim else FG}'>{c}</span>")
        self.time.set_markup("".join(spans))
        self.action.set_label(icon)

    def editing_from_live(self):
        if self.editor is None:
            _, left = timer_state()
            self.editor = Editor(left)
        return self.editor

    def act(self):
        if self.alert:
            return
        st, _ = timer_state()
        if self.editor is not None:
            if self.editor.secs > 0:
                tsh("start", self.editor.secs)
                if st == "idle":
                    Gtk.main_quit()
                    return
                self.editor = None
        elif st == "running":
            tsh("pause")
        elif st == "paused":
            tsh("resume")
        self.render()

    def on_key(self, _w, ev):
        k = Gdk.keyval_name(ev.keyval) or ""
        if self.alert:  # only Esc while it's flashing: a surprised keypress does nothing
            if k == "Escape":
                self.quit()
            return True
        st, _ = timer_state()
        if k == "Escape":
            self.leave()
            return True
        elif k in ("Return", "KP_Enter", "space"):
            self.act()
            return True
        elif k in ("Up", "Down", "KP_Up", "KP_Down"):
            d = 60 if k.endswith("Up") else -60
            if self.editor is not None:
                self.editor.step(d)
                self.edited()
            elif timer_state()[1] + d <= 0:
                self.editor = Editor(0)  # arrows down past zero: 00:00, cancels on exit
            else:
                tsh("adjust", d)
        elif len(k) == 1 and k.isdigit() or k.startswith("KP_") and k[3:].isdigit():
            self.editing_from_live()
            if self.editor.typed is None:
                self.editor.typed = ""  # first digit starts a fresh entry
            self.editor.digit(int(k[-1]))
            self.edited()
        elif k in ("BackSpace", "Delete", "KP_Delete"):
            self.editing_from_live().backspace()
            self.edited()
        self.render()
        return True


TimerWindow().show_all()
Gtk.main()
