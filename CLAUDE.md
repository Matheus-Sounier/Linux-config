# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Personal dotfiles for **Debian 13 (trixie) + Hyprland**, cloned to `~/dotfiles`. There is no build or test suite; "running" the repo means `install.sh` on a fresh Debian machine, and most configs take effect via symlinks. The owner communicates in Brazilian Portuguese; code, comments, commit messages and README are in English.

## How files reach the system

`install.sh` symlinks repo paths into place (lists `CONFIG_DIRS` and `HOME_FILES` at the top of the script):
- `~/.config/<dir>` → `~/dotfiles/<dir>` for most top-level folders (hypr, kitty, waybar, wofi, swaync, mpv, gtk, qt, ...).
- `~/.bashrc`, `~/.profile`, `~/.bash_logout`, `~/.inputrc`, `~/.tmux.conf`, `~/.vimrc` → files in the repo.

Because they are symlinks, editing under `~/.config` edits the repo. When adding a new config file/dir, also add it to `CONFIG_DIRS`/`HOME_FILES` and the README symlink table. Not linked: `wallpaper_anime/` (read in place by `hypr/scripts/wallpaper_front.sh`), `systemd/` (obsolete), `reboot.sh`.

Session startup: `.profile` runs `exec Hyprland` on TTY1 (no display manager). Hyprland autostarts waybar, swaync, awww-daemon + wallpaper script, cliphist and hypridle from `hypr/configs/exec.lua`.

## install.sh

Nine idempotent steps (backports, apt, VS Code/DBeaver repos, timezone/keyboard, clone/pull, symlinks, fonts, Rust + awww build, flatpak/audio). Every step must check before acting so the script can be re-run safely; existing files at link targets are moved to `~/dotfiles-backup-<date>`. Hyprland packages come from `trixie-backports` and all apt packages are installed in a single transaction to avoid library conflicts. Network fetches that can flake (awww from Codeberg) retry and record a warning instead of aborting. Validate with `bash -n install.sh`.

## Hyprland (Lua config, Hyprland 0.55+)

The config is **Lua**, not hyprlang: entry point `hypr/hyprland.lua` clears `package.loaded` and `require`s the modules in `hypr/configs/*.lua` and `hypr/theme/theme.lua` (so `hyprctl reload` re-reads them). API stubs live in `/usr/share/hypr/stubs/hl.meta.lua`; the upstream example is `/usr/share/hypr/hyprland.lua`.

- Validate after any change: `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua` (must print `config ok`), then `hyprctl reload`.
- `hyprctl dispatch <x>` now evaluates **Lua**, so old-style strings like `hyprctl dispatch resizeactive 10 0` fail. In binds use dispatchers directly, e.g. `hl.dsp.window.resize({ x = 10, y = 0, relative = true })`, `hl.dsp.window.fullscreen({ mode = "maximized" })`. To probe a dispatcher's arguments safely: `hyprctl dispatch 'hl.dsp.window.resize({ x = 0, y = 0, relative = true })'`.
- Monitors: `hypr/configs/display.lua` holds the single-screen default (laptop `eDP-1`) and loads the git-ignored `hypr/configs/display_local.lua` if present, for per-machine multi-monitor layouts. Identify monitors by `desc:` (from `hyprctl monitors all`), not port names. Never commit `display_local.lua`.

## Other pieces

- **kitty:** `kitty/kitty.conf` only `include`s files from `kitty/configs/` and `kitty/theme/`; the active palette is chosen by the `include theme/<name>.conf` line. `kitty/scripts/search.py` is a custom scrollback search kitten.
- **waybar:** `waybar/config` + `waybar/json/*.json` for modules, `waybar/style.css` importing `waybar/css/*.css`.
- **Shell:** `.bashrc` holds aliases, prompt and shared history; key bindings (Ctrl+Backspace / Ctrl+Delete word deletion) are in `.inputrc`.
- Not managed by the repo: Firefox prefs live in `~/.config/mozilla/firefox/<profile>/user.js` (profile name differs per machine).

## Docs

`README.md` documents installation, the symlink table, what changed and why, monitors, and a TODO list. Keep it in sync when changing install steps, links or keybindings.
