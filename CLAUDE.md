# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Arch Linux dotfiles managed with **GNU Stow**. Each top-level directory is a Stow package that mirrors the home directory structure. Running `stow <package>` creates symlinks from `~` into the package directory.

## Common Commands

```bash
# Sync all dotfiles and backup package list
~/.dotfiles/sync.sh

# Stow a single package
cd ~/.dotfiles && stow <package>

# Unstow a package
cd ~/.dotfiles && stow -D <package>

# Restow (re-create symlinks, useful after moving files)
cd ~/.dotfiles && stow -R <package>

# Save current i3 workspace layouts
~/.scripts/i3_save.sh

# Restore i3 workspace layouts
~/.scripts/i3_restore.sh
```

## Repository Structure

Each top-level directory is a Stow package. The directory structure inside each package mirrors the home directory:

```
alacritty/.config/alacritty/alacritty.toml
    → ~/.config/alacritty/alacritty.toml
```

**Packages:** `alacritty`, `albert`, `arch`, `dunst`, `flameshot`, `git`, `gtk`, `i3`, `i3-resurrect`, `lvim`, `picom`, `pistol`, `polybar`, `ranger`, `redshift`, `rofi`, `scripts`, `spicetify`, `sptlrx`, `thunar`, `vim`, `vis`, `X-Settings`, `zathura`, `zsh`, `sway`, `waybar`, `networkmanager-dmenu`, `pipewire`, `gammastep`, `splash`

Scripts live in `scripts/.scripts/` and are added to `$PATH` via `.zshrc`.

`splash/.local/bin/claude-local` starts Claude Code against Splash, the local model on the Mac Studio. The Splash URL and API key are not in this repo: they live in `~/.config/splash/host` and `~/.config/splash/key` (untracked, mode 600). Never commit either.

## Key Architecture Notes

- **Theme:** Catppuccin Mocha throughout (polybar, dunst, rofi, FZF, zathura, lock screen)
- **Dark mode (2026-12-08):** `gtk-application-prefer-dark-theme=true` in `gtk/.config/gtk-3.0/settings.ini` (GTK3 apps load the theme's bundled `gtk-dark.css`) **plus** `gsettings set org.gnome.desktop.interface color-scheme prefer-dark` — the gsettings half lives in dconf, NOT the repo; re-run it after a fresh install (portal-gtk relays it to Electron apps like Caprine)
- **Shell:** Zsh with Powerlevel10k prompt; aliases `vim→lvim`, `ls→eza`, `cat→bat`, `ra→ranger`
- **Editor:** LunarVim (`lvim`) as `$EDITOR`
- **WM:** i3 with polybar (status bar), picom (compositor), dunst (notifications), albert/rofi (launchers)
- **Sway (migration in progress):** SwayFX (AUR `swayfx`) with waybar; start from a TTY with `~/.config/sway/start-sway.sh` (sets `--unsupported-gpu`, GTK text scale, Sway-only PATH for `sway/bin/rofi`). Effects in `sway/.config/sway/fx.conf` (rounded corners, no borders/shadows; NVIDIA border AA bug). Dictation: hyprwhspr (AUR), `Alt+Shift+D`; Sway starts its user service (the unit wants graphical-session.target, which Sway never activates). Session save/restore replaces i3-resurrect: `scripts/session.py` (workspace/scratchpad/floating per window, matched by app + title), `session-restore.sh` at startup (ends by focusing workspace 10, the widgets), `power.sh` saves before logout/reboot/poweroff
- **i3 workspaces:** Persisted via i3-resurrect; save/restore scripts handle workspaces 1–9 + scratch
- **Lock screen:** `lock.sh` uses i3lock-color with blurred wallpaper; `auto_lock.sh` uses xidlehook (14min warning, 15min lock, 16min suspend); respects active audio playback
- **Audio:** `pipewire` package adds a "Speakers" sink (`monitor_left`): stereo on the left (HDMI) monitor with its own volume. Needs the NVIDIA HDMI card on the Pro Audio profile (WirePlumber remembers it); raw `pro-output-*` sinks stay at 100% and are skipped by next-node. After a resume the NVIDIA HDMI audio plays silence (the device keeps streaming, the monitor hears nothing); swayidle's `after-resume` runs `sway/scripts/after-resume.sh`, which calls `hdmi-audio-reset.sh` (turns the card profile off and back on) and re-runs `widgets.sh` (the floating widgets on workspace 10 lose their size and position when the monitors disconnect during sleep). A two-monitor L/R sink (`monitor_stereo`) is kept commented out in the same file
- **Sway notes not stored here:** Zoom runs under XWayland (`xwayland=true` in `~/.config/zoomus.conf`, kept out of the repo because Zoom writes account state there; native Wayland gives a black self-view on NVIDIA). Chrome must keep `chrome://flags/#enable-vulkan` off on Wayland (corrupted frames). NVIDIA driver pinned to 615.78.08 (`nvidia-open-dkms`, `IgnorePkg` in /etc/pacman.conf): 620.x has multi-monitor page-flip timeouts under Wayland. Known resume bug on 615.78.08 (NVIDIA/open-gpu-kernel-modules#1586, open): the driver logs a semaphore-surface fence error during kernel resume, after which Sway (~3 s stall per pointer move on DP-2) or an app (kitty spinning at 100% CPU with a frozen frame) can hang; re-login or kill the app. Delays in nvidia-sleep.sh don't help (the error fires before userspace thaws). Auto-suspend stays on by choice (2026-12-09); kitty is the app usually hit, so `sway/bin/kitty` (a PATH wrapper like `sway/bin/rofi`) runs it with `__NV_DISABLE_EXPLICIT_SYNC=1` (workaround from that issue, on trial since 2026-12-09; delete the wrapper to undo). LightDM login: the swayfx package's `/usr/share/wayland-sessions/sway.desktop` is edited to `Exec=/home/michmich455/.config/sway/start-sway.sh` (plain `sway` refuses to start on NVIDIA and skips this repo's env setup), and protected from swayfx upgrades by `NoUpgrade = usr/share/wayland-sessions/sway.desktop` in /etc/pacman.conf; after an upgrade, check for `sway.desktop.pacnew` and merge any changes by hand. LightDM greeter: web-greeter 4.0 (AUR; replaced nody-greeter 2026-12-08) with the Litarvan theme (`theme = "litarvan"` in /etc/lightdm/web-greeter.toml; old nody config backed up as web-greeter.yml.nody-backup). 4.0 reads each theme's `index.toml` but its themes ship only `index.yml`, so hand-made `index.toml` files (`primary-html = "index.html"`, `secondary-html = "secondary.html"`, hyphens required) sit in /usr/share/web-greeter/themes/{gruvbox,dracula,litarvan}: without them every monitor shows the login form. If a web-greeter update fails with "exists in filesystem", delete those index.toml files and update again. Litarvan's wallpapers are preset to match Sway: copies of ~/.wallpapers/wallpaper.png and evening_right.png at /usr/share/backgrounds/greeter-{left,right}.png (the greeter can't read /home), forced by a one-line localStorage script in the theme's index.html and a `.bg` CSS override in its secondary.html (originals saved as *.orig); re-copy the PNGs after changing wallpapers. Greeter scaling + setup screen: the greeter's X server shows the 4K screens at 1x (QT_SCALE_FACTOR never reached web-greeter, measured with a console probe in /var/log/lightdm/seat0-greeter.log), so Litarvan's own zoom:2 overflowed the screens; the patched index.html/secondary.html carry a CSS block that uses zoom 1.75 and divides the full-screen heights by 1.75. web-greeter 4.0.0 also keeps no localStorage between starts (Qt 6 default profile), so the pages preset Litarvan's settings (`first:false`, user, Sway session, accent color #ea76cb) or it opens its setup screen every time; changes made in Litarvan's settings don't stick. The user's AccountsService icon (it pointed at a missing ~/.face, which the greeter can't read) is set to Litarvan's own blank-avatar PNG, stored by AccountsService at /var/lib/AccountsService/icons/michmich455. Hyprland removed 2026-12-08 (hyprlock and its libs kept for the Sway lock screen; xorg-xwayland marked explicit so it stays)
- **Waybar power menu:** `group/power` drawer opens on hover (Waybar can't do "open on hover, stay open": hover mode closes on leave, click mode needs a click to close). To make it forgiving, the bar window is 46px with the 26px pills centered by CSS margins; `#power.expanded` swaps its margins for transparent borders, so while open the cursor can stray to the bar window's edges. Sway's `workspace N gaps bottom -10` (1-10) gives back the extra exclusive zone; per-workspace gaps only apply to workspaces created after they are set (or `gaps bottom current set -10` on each)
- **Waybar timer (self-contained in `waybar/`):** `scripts/timer.sh` (state + logic; module `custom/timer`, its own pill directly left of brightness, `signal` 9; right-click cancels) and `scripts/timer-ui.py` (the window: a GTK3 gtk-layer-shell overlay, a big mm:ss and one ▶/⏸ button). Idle it opens at 20:00: Up/Down ±1 min, digits type microwave-style so 3 3 3 gives 03:33, Backspace/Delete remove a digit, ▶ starts. While running it shows the live countdown: ⏸/▶ pause and resume (with a higher/lower blip), Up/Down adjust the running timer, typing + ▶ restarts with a new time. Esc, an outside click or the bar icon closes it. Edits of a live timer always reach the bar (`timer.sh set SECS`): paused, each keystroke sets the new time at once and it stays paused; running, the typed time is applied on close or ▶ (not per keystroke, or a half-typed 00:05 could ring); an edit down to 00:00 (Backspace, or Down past zero) cancels the timer on close, back to idle. Time's up: `fullscreen disable`, beeps (a `setsid` group that `timer.sh silence` kills) and the same window in alert mode, showing 00:00 with its border flashing pink and the button hidden; after 5 s it resets to the idle window set to the original length (beeps stop), and Esc dismisses it earlier. The window sets its process name (`timer-ui`, or `timer-alert` while flashing) so `pkill -x` finds it. Colors: digits white, colon and untyped digits dim, Mocha mauve `#CBA6F7` for the button, the faint border and the running pill; paused pill light; pink for the alarm flash, red for the bar's done pill. Sounds (`alarm`/`play`/`pause.wav` in `~/.cache/waybar-timer/`) are generated by `timer.sh` on first use. State in `$XDG_RUNTIME_DIR/waybar-timer` (`TIMER_STATE_DIR` overrides it for testing); the waiter polls the wall clock so a suspend can't delay the alarm. Needs python-gobject, gtk-layer-shell, pw-play, Adwaita Sans and Iosevka Nerd Font
- **Brightness:** External monitor brightness via ddcutil (`brightness_control.sh`, ±15%, both monitors kept in sync)
- **File preview:** `pistol` for file type previews; `preview_ueber.sh` for FZF integration
- **Package list backup:** `sync.sh` runs `pacman -Qe > arch/pkglist.txt` automatically

## Adding a New Package

1. Create the package directory mirroring home structure: `<pkg>/.config/<app>/`
2. Place config files inside
3. Add the package name to the `programs` array in `sync.sh`
4. Run `stow <pkg>` from `~/.dotfiles/`
