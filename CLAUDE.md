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

**Packages:** `alacritty`, `albert`, `arch`, `dunst`, `flameshot`, `git`, `gtk`, `i3`, `i3-resurrect`, `lvim`, `picom`, `pistol`, `polybar`, `ranger`, `redshift`, `rofi`, `scripts`, `spicetify`, `sptlrx`, `thunar`, `vim`, `vis`, `X-Settings`, `zathura`, `zsh`, `sway`, `waybar`, `networkmanager-dmenu`, `pipewire`, `gammastep`

Scripts live in `scripts/.scripts/` and are added to `$PATH` via `.zshrc`.

## Key Architecture Notes

- **Theme:** Catppuccin Mocha throughout (polybar, dunst, rofi, FZF, zathura, lock screen)
- **Dark mode (2026-12-08):** `gtk-application-prefer-dark-theme=true` in `gtk/.config/gtk-3.0/settings.ini` (GTK3 apps load the theme's bundled `gtk-dark.css`) **plus** `gsettings set org.gnome.desktop.interface color-scheme prefer-dark` — the gsettings half lives in dconf, NOT the repo; re-run it after a fresh install (portal-gtk relays it to Electron apps like Caprine)
- **Shell:** Zsh with Powerlevel10k prompt; aliases `vim→lvim`, `ls→eza`, `cat→bat`, `ra→ranger`
- **Editor:** LunarVim (`lvim`) as `$EDITOR`
- **WM:** i3 with polybar (status bar), picom (compositor), dunst (notifications), albert/rofi (launchers)
- **Sway (migration in progress):** SwayFX (AUR `swayfx`) with waybar; start from a TTY with `~/.config/sway/start-sway.sh` (sets `--unsupported-gpu`, GTK text scale, Sway-only PATH for `sway/bin/rofi`). Effects in `sway/.config/sway/fx.conf` (rounded corners, no borders/shadows; NVIDIA border AA bug). Dictation: hyprwhspr (AUR), `Alt+Shift+D`; Sway starts its user service (the unit wants graphical-session.target, which Sway never activates); waybar `custom/hyprwhspr` runs `waybar/scripts/hyprwhspr.sh` (status every 1 s only while recording, else 10 s, instant refresh via a FIFO). Session save/restore replaces i3-resurrect: `scripts/session.py` (workspace/scratchpad/floating per window, matched by app + title), `session-restore.sh` at startup, `power.sh` saves before logout/reboot/poweroff
- **i3 workspaces:** Persisted via i3-resurrect; save/restore scripts handle workspaces 1–9 + scratch
- **Lock screen:** `lock.sh` uses i3lock-color with blurred wallpaper; `auto_lock.sh` uses xidlehook (14min warning, 15min lock, 16min suspend); respects active audio playback
- **Audio:** `pipewire` package adds a "Speakers" sink (`monitor_left`): stereo on the left (HDMI) monitor with its own volume. Needs the NVIDIA HDMI card on the Pro Audio profile (WirePlumber remembers it); raw `pro-output-*` sinks stay at 100% and are skipped by next-node. A two-monitor L/R sink (`monitor_stereo`) is kept commented out in the same file
- **Sway notes not stored here:** Zoom runs under XWayland (`xwayland=true` in `~/.config/zoomus.conf`, kept out of the repo because Zoom writes account state there; native Wayland gives a black self-view on NVIDIA). Chrome must keep `chrome://flags/#enable-vulkan` off on Wayland (corrupted frames). NVIDIA driver pinned to 615.78.08 (`nvidia-open-dkms`, `IgnorePkg` in /etc/pacman.conf): 620.x has multi-monitor page-flip timeouts under Wayland. LightDM login: the swayfx package's `/usr/share/wayland-sessions/sway.desktop` is edited to `Exec=/home/michmich455/.config/sway/start-sway.sh` (plain `sway` refuses to start on NVIDIA and skips this repo's env setup), and protected from swayfx upgrades by `NoUpgrade = usr/share/wayland-sessions/sway.desktop` in /etc/pacman.conf; after an upgrade, check for `sway.desktop.pacnew` and merge any changes by hand. LightDM greeter: web-greeter 4.0 (AUR; replaced nody-greeter 2026-12-08) with the Litarvan theme (`theme = "litarvan"` in /etc/lightdm/web-greeter.toml; old nody config backed up as web-greeter.yml.nody-backup). 4.0 reads each theme's `index.toml` but its themes ship only `index.yml`, so hand-made `index.toml` files (`primary-html = "index.html"`, `secondary-html = "secondary.html"`, hyphens required) sit in /usr/share/web-greeter/themes/{gruvbox,dracula,litarvan}: without them every monitor shows the login form. If a web-greeter update fails with "exists in filesystem", delete those index.toml files and update again. Litarvan's wallpapers are preset to match Sway: copies of ~/.wallpapers/wallpaper.png and evening_right.png at /usr/share/backgrounds/greeter-{left,right}.png (the greeter can't read /home), forced by a one-line localStorage script in the theme's index.html and a `.bg` CSS override in its secondary.html (originals saved as *.orig); re-copy the PNGs after changing wallpapers. Greeter scaling + setup screen: the greeter's X server shows the 4K screens at 1x (QT_SCALE_FACTOR never reached web-greeter, measured with a console probe in /var/log/lightdm/seat0-greeter.log), so Litarvan's own zoom:2 overflowed the screens; the patched index.html/secondary.html carry a CSS block that uses zoom 1.75 and divides the full-screen heights by 1.75. web-greeter 4.0.0 also keeps no localStorage between starts (Qt 6 default profile), so the pages preset Litarvan's settings (`first:false`, user, Sway session, accent color #ea76cb) or it opens its setup screen every time; changes made in Litarvan's settings don't stick. The user's AccountsService icon (it pointed at a missing ~/.face, which the greeter can't read) is set to Litarvan's own blank-avatar PNG, stored by AccountsService at /var/lib/AccountsService/icons/michmich455. Hyprland removed 2026-12-08 (hyprlock and its libs kept for the Sway lock screen; xorg-xwayland marked explicit so it stays)
- **Brightness:** External monitor brightness via ddcutil (`brightness_control.sh`, ±15%, both monitors kept in sync)
- **File preview:** `pistol` for file type previews; `preview_ueber.sh` for FZF integration
- **Package list backup:** `sync.sh` runs `pacman -Qe > arch/pkglist.txt` automatically

## Adding a New Package

1. Create the package directory mirroring home structure: `<pkg>/.config/<app>/`
2. Place config files inside
3. Add the package name to the `programs` array in `sync.sh`
4. Run `stow <pkg>` from `~/.dotfiles/`
