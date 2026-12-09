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
- **Sway (migration in progress):** SwayFX (AUR `swayfx`) with waybar; start from a TTY with `~/.config/sway/start-sway.sh` (sets `--unsupported-gpu`, GTK text scale, Sway-only PATH for `sway/bin/rofi`). Effects in `sway/.config/sway/fx.conf` (rounded corners, no borders/shadows; NVIDIA border AA bug). Session save/restore replaces i3-resurrect: `scripts/session.py` (workspace/scratchpad/floating per window, matched by app + title), `session-restore.sh` at startup, `power.sh` saves before logout/reboot/poweroff
- **i3 workspaces:** Persisted via i3-resurrect; save/restore scripts handle workspaces 1–9 + scratch
- **Lock screen:** `lock.sh` uses i3lock-color with blurred wallpaper; `auto_lock.sh` uses xidlehook (14min warning, 15min lock, 16min suspend); respects active audio playback
- **Audio:** `pipewire` package adds a "Speakers" sink (`monitor_left`): stereo on the left (HDMI) monitor with its own volume. Needs the NVIDIA HDMI card on the Pro Audio profile (WirePlumber remembers it); raw `pro-output-*` sinks stay at 100% and are skipped by next-node. A two-monitor L/R sink (`monitor_stereo`) is kept commented out in the same file
- **Sway notes not stored here:** Zoom runs under XWayland (`xwayland=true` in `~/.config/zoomus.conf`, kept out of the repo because Zoom writes account state there; native Wayland gives a black self-view on NVIDIA). Chrome must keep `chrome://flags/#enable-vulkan` off on Wayland (corrupted frames). NVIDIA driver pinned to 615.78.08 (`nvidia-open-dkms`, `IgnorePkg` in /etc/pacman.conf): 620.x has multi-monitor page-flip timeouts under Wayland
- **Brightness:** External monitor brightness via ddcutil (`brightness_control.sh`, ±15%, both monitors kept in sync)
- **File preview:** `pistol` for file type previews; `preview_ueber.sh` for FZF integration
- **Package list backup:** `sync.sh` runs `pacman -Qe > arch/pkglist.txt` automatically

## Adding a New Package

1. Create the package directory mirroring home structure: `<pkg>/.config/<app>/`
2. Place config files inside
3. Add the package name to the `programs` array in `sync.sh`
4. Run `stow <pkg>` from `~/.dotfiles/`
