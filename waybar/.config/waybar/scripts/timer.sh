#!/usr/bin/env bash
# Countdown timer for waybar (custom/timer, its own pill right of downloads).
#   timer.sh status        JSON for waybar: idle icon, or the time left (00:00)
#   timer.sh pick          left-click: open (or close) the timer window, timer-ui.py
#   timer.sh cancel        right-click: stop the timer
# Used by timer-ui.py:
#   timer.sh state         "idle|running|paused|ringing <seconds left> <length>"
#   timer.sh start SECS    start a new timer (replaces a running or paused one)
#   timer.sh pause | resume
#   timer.sh adjust SECS   add (or, negative, remove) time from a running/paused timer
# When it ends: un-fullscreen the focused window and beep while the timer window shows 00:00
# with a flashing pink border (timer-ui.py alert); after 5 s it all resets to the normal
# window set to the same length, ▶ ready to start it again. Esc dismisses it earlier.
# ▶ (start/resume) and ⏸ (pause) each give a short blip, higher for ▶, lower for ⏸.
set -u
self=$(readlink -f "$0")
dir=$(dirname "$self")
run=${TIMER_STATE_DIR:-${XDG_RUNTIME_DIR:-/tmp}/waybar-timer}   # end | paused, len, pid, ringing (override: testing)
cache=${XDG_CACHE_HOME:-$HOME/.cache}/waybar-timer # beep sound
mkdir -p "$run" "$cache"

FG='#D9E0EE' BG='#1E1D2F' DIM='#6E6C7E'   # waybar/style.css palette
ACCENT='#CBA6F7'                          # Catppuccin Mocha mauve (@mauve in style.css)
PINK='#F5C2E7'                            # @pink: the time's-up window's flashing border
FONT='Adwaita Sans'
ICON_IDLE='󰔛' ICON_RUN='󰔟' ICON_PAUSE='󰏤'
MAX=$((600 * 60))                         # 10 hours

refresh() { pkill -RTMIN+9 -x waybar 2>/dev/null; }    # "signal": 9 in config.jsonc
now() { date +%s; }
fmt() {   # seconds -> 00:00 (minutes:seconds; minutes go past 99 for long timers)
  printf '%02d:%02d' $(($1/60)) $(($1%60))
}
left() { local l=$(( $(<"$run/end") - $(now) )); (( l < 0 )) && l=0; echo $l; }

state() {
  if [[ -f $run/ringing ]]; then echo "ringing 0 0"
  elif [[ -f $run/end ]]; then echo "running $(left) $(<"$run/len")"
  elif [[ -f $run/paused ]]; then echo "paused $(<"$run/paused") $(<"$run/len")"
  else echo "idle 0 0"; fi
}

status() {
  local st l len; read -r st l len < <(state)
  case $st in
    ringing) printf '{"text":"%s done","class":"ringing","tooltip":"Time'"'"'s up"}\n' "$ICON_RUN" ;;
    running) printf '{"text":"%s %s","class":"running","tooltip":"%s timer · right-click to cancel"}\n' \
               "$ICON_RUN" "$(fmt "$l")" "$(fmt "$len")" ;;
    paused)  printf '{"text":"%s %s","class":"paused","tooltip":"Paused · right-click to cancel"}\n' \
               "$ICON_PAUSE" "$(fmt "$l")" ;;
    *)       printf '{"text":"%s","class":"idle","tooltip":"Timer"}\n' "$ICON_IDLE" ;;
  esac
}

stop_waiter() { [[ -f $run/pid ]] && kill "$(<"$run/pid")" 2>/dev/null; rm -f "$run/pid"; }

cancel() {
  stop_waiter
  rm -f "$run/end" "$run/paused" "$run/len" "$run/ringing"
  refresh
}

run_waiter() { setsid -f "$self" wait-end >/dev/null 2>&1; }

start() {   # seconds
  local s=$1; (( s < 1 )) && return; (( s > MAX )) && s=$MAX
  cancel
  echo "$s" > "$run/len"
  echo $(( $(now) + s )) > "$run/end"
  run_waiter; refresh; blip play
}

pause() {
  [[ -f $run/end ]] || return
  left > "$run/paused"; rm -f "$run/end"; stop_waiter; refresh; blip pause
}

resume() {
  [[ -f $run/paused ]] || return
  echo $(( $(now) + $(<"$run/paused") )) > "$run/end"; rm -f "$run/paused"
  run_waiter; refresh; blip play
}

adjust() {   # +/- seconds; never below 1 s left, never above MAX
  local d=$1 l len
  if [[ -f $run/end ]]; then l=$(left)
  elif [[ -f $run/paused ]]; then l=$(<"$run/paused")
  else return; fi
  l=$(( l + d )); (( l < 1 )) && l=1; (( l > MAX )) && l=$MAX
  if [[ -f $run/end ]]; then echo $(( $(now) + l )) > "$run/end"; else echo "$l" > "$run/paused"; fi
  len=$(( $(<"$run/len") + d )); (( len < l )) && len=$l; echo "$len" > "$run/len"
  refresh
}

set_time() {   # seconds: replace the time left (and the length) of a running or paused timer
  local s=$1; (( s < 1 )) && return; (( s > MAX )) && s=$MAX
  if [[ -f $run/end ]]; then echo $(( $(now) + s )) > "$run/end"
  elif [[ -f $run/paused ]]; then echo "$s" > "$run/paused"
  else return; fi
  echo "$s" > "$run/len"
  refresh
}

sound() {   # make a sound once with the python stdlib, print its path: alarm | play | pause
  local f=$cache/$1.wav
  [[ -s $f ]] || python3 - "$f" "$1" <<'EOF'
import math, struct, sys, wave
rate = 48000
def tone(sec, hz, vol=0.45):
    n = int(rate * sec); fade = int(rate * 0.005)
    return [vol * math.sin(2 * math.pi * hz * i / rate) * min(1, i / fade, (n - i) / fade) for i in range(n)]
def gap(sec): return [0.0] * int(rate * sec)
samples = {
    "alarm": tone(.12, 1000) + gap(.08) + tone(.12, 1000) + gap(.08) + tone(.12, 1000) + gap(.6),
    "play":  tone(.07, 1320, .35),   # start / resume: short, higher
    "pause": tone(.07, 880, .35),    # pause: short, lower
}[sys.argv[2]]
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
    w.writeframes(b"".join(struct.pack("<h", int(s * 32767)) for s in samples))
EOF
  echo "$f"
}

# button feedback; detached, with its output closed so callers (timer-ui.py) don't wait on it
blip() { pw-play "$(sound "$1")" >/dev/null 2>&1 & }

wait_end() {
  echo $$ > "$run/pid"
  # poll the wall clock (not one long sleep) so a suspend can't push the alarm back; the
  # end time can change under us (adjust), and pause/cancel/replace remove it or the pid
  while :; do
    [[ -f $run/pid && $(<"$run/pid") == "$$" && -f $run/end ]] || exit 0
    (( $(now) >= $(<"$run/end") )) && break
    sleep 0.5
  done
  local len; len=$(<"$run/len")
  rm -f "$run/end"; touch "$run/ringing"; refresh
  pkill -x timer-ui 2>/dev/null
  swaymsg -q fullscreen disable
  local snd; snd=$(sound alarm)
  # beeper in its own process group (setsid), so silence can stop the loop and pw-play at once
  setsid bash -c 'for _ in $(seq 60); do pw-play "$1"; done' _ "$snd" >/dev/null 2>&1 &
  echo $! > "$run/beeper"
  # the window flashes for 5 s, then calls `timer.sh silence` and turns into the normal
  # timer window set to $len (Esc before that silences too)
  setsid -f "$dir/timer-ui.py" "$self" "$FG" "$DIM" "$ACCENT" "$BG" "$FONT" alert "$len" "$PINK" \
    >/dev/null 2>&1
  local _i; for _i in $(seq 240); do [[ -f $run/ringing ]] || break; sleep 0.5; done
  silence   # safety net (window gone or never shown): at most 2 minutes of beeping
  rm -f "$run/pid" "$run/len"
}

silence() {   # end the time's-up state: stop the beeps, back to idle
  [[ -f $run/beeper ]] && kill -- -"$(<"$run/beeper")" 2>/dev/null
  rm -f "$run/beeper" "$run/ringing"; refresh
}

pick() {   # toggle the timer window
  pkill -x timer-ui && exit 0
  [[ -f $run/ringing ]] && exit 0
  swaymsg -q fullscreen disable
  exec "$dir/timer-ui.py" "$self" "$FG" "$DIM" "$ACCENT" "$BG" "$FONT"
}

case ${1:-status} in
  status) status ;;
  state) state ;;
  pick) pick ;;
  cancel) cancel ;;
  start) start "$2" ;;
  pause) pause ;;
  resume) resume ;;
  adjust) adjust "$2" ;;
  set) set_time "$2" ;;
  silence) silence ;;
  wait-end) wait_end ;;
esac
