# Dotfiles

This repository contains my Debian + Hyprland configuration. On a computer running **Debian 13 (trixie)**, run the installer and reboot to set it up.

## Install on a new machine

1. Install Debian 13 and create a user with `sudo` access.
2. Log in to a terminal (TTY) and run:

```bash
wget -qO install.sh https://raw.githubusercontent.com/Matheus-Sounier/Linux-config/master/install.sh
bash install.sh
```

3. Place the lock-screen image at `~/Pictures/wallpaper/windows.jpeg`.
4. Reboot and log in on **TTY1**. Hyprland starts automatically.

Do not run the installer as root or pipe a download directly to `bash`. It will ask for your `sudo` password once. If `~/dotfiles` already exists, it runs `git pull`; completed steps are skipped, so you can safely rerun it. If the awww download fails, the installer retries three times and continues with the remaining steps. Run it again later to retry.

## What `install.sh` does

| Step | Action |
|---|---|
| Checks | Confirms Debian, non-root execution, and `sudo` availability |
| 1. Backports | Enables `trixie-backports` if needed (for newer Hyprland packages) |
| 2. Packages | Installs packages in one `apt` run, preferring `trixie-backports` where available |
| 3. VS Code and DBeaver | Adds the official Microsoft and DBeaver repositories and installs `code` and `dbeaver-ce` |
| 4. Time zone and keyboard | Sets `America/Manaus` and the `br` / `abnt2` keyboard layout for TTY and graphical sessions |
| 5. Dotfiles | Clones this repository to `~/dotfiles`, or updates it if it already exists |
| 6. Symlinks | Creates the links listed below; existing files are moved to `~/dotfiles-backup-<date>` |
| 7. Fonts | Downloads **Maple Mono NF** and **JetBrainsMono Nerd Font** from GitHub to `~/.local/share/fonts` |
| 8. Rust and awww | Installs Rust with the official rustup installer and builds **awww** (wallpaper utility) in `~/.cargo/bin`; retries downloads three times |
| 9. Flatpak and audio | Adds Flathub, installs **pwvucontrol** if needed, and enables PipeWire |

### Installed packages

- **Desktop:** hyprland, hyprlock, hypridle, xdg-desktop-portal-hyprland (backports), kitty, waybar, wofi, sway-notification-center (swaync), xsettingsd, xdg-desktop-portal-gtk
- **Audio:** pipewire, pipewire-pulse, wireplumber, pamixer
- **Utilities:** cliphist, wl-clipboard, brightnessctl, playerctl, grim, slurp, socat, libnotify-bin, jq
- **Applications:** firefox-esr, mpv, qimgv, thunar, tmux, vim, fastfetch, fzf, flatpak, code (VS Code), dbeaver-ce
- **Qt themes:** qt-style-kvantum, qt5ct, qt6ct
- **awww build dependencies:** build-essential, pkg-config, libwayland-dev, wayland-protocols, liblz4-dev
- **Base tools:** git, curl, wget, gpg, ca-certificates, unzip, zip, fontconfig

### Symlinks

| System path | Target |
|---|---|
| `~/.config/<directory>` | `~/dotfiles/<directory>` for: btop, fastfetch, gtk-3.0, gtk-4.0, hypr, kitty, Kvantum, mpv, qimgv, qt5ct, qt6ct, swaync, Thunar, waybar, wofi, xsettingsd |
| `~/.bashrc`, `~/.profile`, `~/.bash_logout` | `~/dotfiles/.bashrc`, `.profile`, `.bash_logout` |
| `~/.tmux.conf` | `~/dotfiles/tmux/.tmux.conf` |
| `~/.vimrc` | `~/dotfiles/vim/.vimrc` |
| `~/.inputrc` | `~/dotfiles/.inputrc` (Ctrl+Backspace / Ctrl+Delete delete whole words) |

These are symlinks, so editing a file under `~/.config` also edits the repository copy. To push changes: `cd ~/dotfiles && git add -A && git commit -m "..." && git push`.

The following are not linked: `wallpaper_anime/` (read directly by the wallpaper script), `systemd/` (no longer used; see Clipboard), `reboot.sh`, and `README.md`.

## Configuration changes (Dec 2026)

The following changes made the configuration work across machines and users:

### User-specific paths

| File | Before | After |
|---|---|---|
| `hypr/configs/exec.lua` | `/home/sounier/.cargo/bin/awww-daemon` | `os.getenv("HOME") .. "/.cargo/bin/awww-daemon"` |
| `hypr/configs/exec.lua` | `/home/sounier/dotfiles/hypr/scripts/...` | `os.getenv("HOME") .. "/dotfiles/hypr/scripts/..."` |
| `mpv/mpv.conf` | `/home/sounier/.config/mpv/shaders/...` | `~~/shaders/...` (`~~` is mpv's config directory) |
| `qimgv/savedState.conf` | Favorites under `/home/sounier` | Removed; qimgv recreates them |
| `systemd/.../cliphist.service` (symlink) | `/home/sounier/.config/...` | `../cliphist.service` (relative path) |

### Bug fixes

- **mpv:** Removed stray backslashes from `FSRCNNX_x2...` and `ewa_lanczos`, which prevented the shader and scaler from loading.
- **hyprlock:** Corrected the script directory from `hypr/hyprlock/` to `hypr/hyprlock_scripts/`.
- **.bashrc / .profile:** Rust's `. "$HOME/.cargo/env"` is loaded only when present. They also load `~/.local/bin/env` for tools such as `uv` and `claude`.
- **.profile:** Moved PATH setup before `exec Hyprland`, where it can run during login. Changed the TTY1 check to `${XDG_VTNR:-0}` to handle an unset variable.
- **.bashrc:** Replaced the TTY's password-prompting `sudo loadkeys br-abnt2` with `sudo -n`. The installer configures the ABNT2 keyboard system-wide.

### Fonts

- **kitty:** Split `font_family Maple Mono Regular 12` into `font_family Maple Mono NF` and `font_size 12`.
- **waybar, swaync, wofi:** Use `"Maple Mono NF", "Maple Mono", monospace` to support either installed Maple Mono font.

### Clipboard (SUPER + V)

`exec.lua` stored clipboard history with **clipman**, while `SUPER + V` read from **cliphist**, leaving the history empty. Both now use cliphist, which supports text and images:

```lua
hl.exec_cmd("wl-paste --watch cliphist store")
```

The systemd service `systemd/user/cliphist.service` is no longer needed or linked; it depended on a missing `cliphist-daemon.sh` script.

### Waybar

- **Workspaces:** Replaced Sway's `sway/workspaces` with `hyprland/workspaces`. Mouse scrolling runs `hyprctl dispatch workspace e±1`.
- **Volume:** Replaced nonexistent `toggle-mute` and `audio-level` scripts with `pamixer`: click to mute, scroll to adjust by 5%, and right-click to open **pwvucontrol** (Flatpak).
- **Weather:** Removed `custom/weather` from the bar because its `waybar-wttr` dependency is missing. Its definition remains in `waybar/json/center.json` for possible future use with `wttrbar` and Manaus.
- **Clock and calendar:** Unchanged. Hover over the clock to show the calendar.

### DBeaver

The `SUPER + I` shortcut now opens `dbeaver-ce` (the official package's command), or `dbeaver` if available.

## Keyboard and time

- **Keyboard:** `kb_layout = "br"` and `kb_variant = "abnt2"` in `hypr/configs/input.lua`. The installer also configures `/etc/default/keyboard` and `localectl`.
- **Time zone:** `America/Manaus` (UTC−4).
- **Windows dual boot:** The hardware clock (RTC) intentionally uses local time to match Windows. The installer leaves this unchanged; the `timedatectl` warning can be ignored.

## Monitors

The default configuration uses one display (`eDP-1`, the laptop screen) in `hypr/configs/display.lua`. Hyprland detects external displays automatically, but may place them on the wrong side.

For a machine with multiple displays, use the Git-ignored local file `hypr/configs/display_local.lua`. `display.lua` loads it only when present, so the repository keeps the single-display default while each machine can have its own layout.

To configure a new machine:

1. Run `hyprctl monitors all` and note each display's `description`.
2. Create `~/dotfiles/hypr/configs/display_local.lua` using the commented example in `display.lua`; remove the `--` markers and replace the descriptions.
3. Set `position`: the left display goes at `0x0`; the right display goes at `<left display width>x0` (for example, `1440x0`).
4. Validate without rebooting: `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua` should report `config ok`.

Displays are identified by `desc:` (model and serial number), not by port (`DP-2`, `DP-3`, etc.), so changing ports does not affect their positions.

## TODO

- [ ] Add `windows.jpeg` to `~/Pictures/wallpaper/` for the hyprlock background. Consider adding it to the repository and pointing `hyprlock.conf` to `~/dotfiles/...`.
- [ ] Add Manaus weather to Waybar with `wttrbar` and sun, cloud, and rain icons.
- [ ] The Steam shortcut remains in `hypr/configs/key_exec.lua`, but Steam is not installed on the work machine.
- [ ] qimgv rewrites `qimgv/savedState.conf`; it may occasionally appear as modified in `git status`.
