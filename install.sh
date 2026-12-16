#!/usr/bin/env bash
# Installs Hyprland and dotfiles on Debian 13 (trixie).
# Run as a regular user; safe to run more than once.
set -euo pipefail

# Installation settings
REPO_URL="https://github.com/Matheus-Sounier/Linux-config.git"
DOTFILES="$HOME/dotfiles"
TIMEZONE="America/Manaus"
KB_LAYOUT="br"
KB_MODEL="pc105"
KB_VARIANT="abnt2"
BACKUP="$HOME/dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

# Repository folders that get symlinked into ~/.config
CONFIG_DIRS=(fastfetch gtk-3.0 gtk-4.0 hypr kitty Kvantum mpv qimgv qt5ct qt6ct
             swaync Thunar waybar wofi xsettingsd)

# Repository files that get symlinked into $HOME  ("source:destination")
HOME_FILES=(".bashrc:.bashrc" ".profile:.profile" ".bash_logout:.bash_logout"
            "tmux/.tmux.conf:.tmux.conf" "vim/.vimrc:.vimrc" ".inputrc:.inputrc")

# Debian packages
APT_PACKAGES=(
  # base
  git curl wget gpg ca-certificates unzip zip fontconfig
  # desktop environment
  kitty waybar wofi sway-notification-center xsettingsd xdg-desktop-portal-gtk
  # audio (PipeWire)
  pipewire pipewire-pulse wireplumber pamixer
  # clipboard, brightness, media, screenshots, notifications
  cliphist wl-clipboard brightnessctl playerctl grim slurp socat libnotify-bin jq
  # applications
  firefox-esr mpv qimgv thunar tmux vim fastfetch fzf flatpak
  # Qt themes
  qt-style-kvantum qt5ct qt6ct
  # needed to build awww
  build-essential pkg-config libwayland-dev wayland-protocols liblz4-dev
)

# Packages only available in trixie-backports (recent Hyprland)
BACKPORTS_PACKAGES=(hyprland hyprlock hypridle xdg-desktop-portal-hyprland)

# Flatpak apps (Flathub)
FLATPAK_APPS=(com.saivert.pwvucontrol)

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '    \033[1;33m!\033[0m %s\n' "$*"; WARNINGS+=("$*"); }
die()  { printf '\n\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }
WARNINGS=()

# Creates a symlink; if something already exists at the destination, moves it to the backup
link() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { warn "not found in repository: $src"; return; }
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    ok "already linked: $dst"; return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$BACKUP/$(dirname "${dst#"$HOME"/}")"
    mv "$dst" "$BACKUP/${dst#"$HOME"/}"
    ok "backed up: $dst -> $BACKUP/${dst#"$HOME"/}"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  ok "linked: $dst -> $src"
}

github_asset() {
  curl -fsSL "https://api.github.com/repos/$1/releases/latest" \
    | grep -oE '"browser_download_url": *"[^"]+"' | cut -d'"' -f4 \
    | grep -E "$2" | head -1
}

log "Checking system"
[ "$(id -u)" -ne 0 ] || die "do not run as root. Run as your user: bash install.sh"
. /etc/os-release
[ "${ID:-}" = "debian" ] || die "this script is for Debian (detected: ${ID:-unknown})"
CODENAME="${VERSION_CODENAME:-trixie}"
[ "$CODENAME" = "trixie" ] || warn "intended for Debian 13 (trixie); detected: $CODENAME"
command -v sudo >/dev/null || die "sudo is not installed. As root, run: apt install sudo && usermod -aG sudo $USER"
ok "Debian $CODENAME, user $USER"

echo "    The script will ask for your sudo password once."
sudo -v
# Keep sudo credentials valid while the script runs.
( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
SUDO_KEEPALIVE=$!
TMPDIR_INSTALL="$(mktemp -d)"
trap 'kill "$SUDO_KEEPALIVE" 2>/dev/null; rm -rf "$TMPDIR_INSTALL"' EXIT

log "1/9 Backports repository"
if grep -rqs "${CODENAME}-backports" /etc/apt/sources.list /etc/apt/sources.list.d/; then
  ok "backports already configured"
else
  sudo tee /etc/apt/sources.list.d/debian-backports.sources >/dev/null <<EOF
Types: deb
URIs: http://deb.debian.org/debian
Suites: ${CODENAME}-backports
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
  ok "backports added"
fi

log "2/9 Installing Debian packages (this may take a while)"
sudo apt-get update
# Install in one transaction to avoid conflicts with Hyprland's newer backports libraries.
sudo apt-get install -y -t "${CODENAME}-backports" "${APT_PACKAGES[@]}" "${BACKPORTS_PACKAGES[@]}"
ok "packages installed"

log "3/9 VS Code and DBeaver (official repositories)"
if [ ! -f /etc/apt/sources.list.d/vscode.sources ]; then
  curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > "$TMPDIR_INSTALL/microsoft.gpg"
  sudo install -D -o root -g root -m 644 "$TMPDIR_INSTALL/microsoft.gpg" /usr/share/keyrings/microsoft.gpg
  sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null <<'EOF'
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64,arm64,armhf
Signed-By: /usr/share/keyrings/microsoft.gpg
EOF
  ok "VS Code repository added"
fi
if [ ! -f /etc/apt/sources.list.d/dbeaver.sources ]; then
  curl -fsSL https://dbeaver.io/debs/dbeaver.gpg.key | gpg --dearmor > "$TMPDIR_INSTALL/dbeaver.gpg"
  sudo install -D -o root -g root -m 644 "$TMPDIR_INSTALL/dbeaver.gpg" /usr/share/keyrings/dbeaver.gpg
  sudo tee /etc/apt/sources.list.d/dbeaver.sources >/dev/null <<'EOF'
Types: deb
URIs: https://dbeaver.io/debs/dbeaver-ce
Suites: /
Signed-By: /usr/share/keyrings/dbeaver.gpg
EOF
  ok "DBeaver repository added"
fi
sudo apt-get update
sudo apt-get install -y code dbeaver-ce
ok "VS Code and DBeaver installed"

log "4/9 Time zone ($TIMEZONE) and keyboard ($KB_LAYOUT $KB_VARIANT)"
sudo timedatectl set-timezone "$TIMEZONE"
ok "time zone: $(timedatectl show -p Timezone --value)"
# Keep the hardware clock (RTC) unchanged for Windows dual boot.
sudo localectl set-x11-keymap "$KB_LAYOUT" "$KB_MODEL" "$KB_VARIANT"
# Apply the layout to the TTY as well.
sudo sed -i -e "s/^XKBLAYOUT=.*/XKBLAYOUT=\"$KB_LAYOUT\"/" \
            -e "s/^XKBVARIANT=.*/XKBVARIANT=\"$KB_VARIANT\"/" \
            -e "s/^XKBMODEL=.*/XKBMODEL=\"$KB_MODEL\"/" /etc/default/keyboard
ok "keyboard: $(grep -E '^XKB(LAYOUT|VARIANT)' /etc/default/keyboard | tr '\n' ' ')"

log "5/9 Dotfiles repository at $DOTFILES"
if [ -d "$DOTFILES/.git" ]; then
  if git -C "$DOTFILES" pull --ff-only; then
    ok "repository updated"
  else
    warn "could not update $DOTFILES (local changes?). Continuing with the current version."
  fi
elif [ -e "$DOTFILES" ]; then
  mkdir -p "$BACKUP"; mv "$DOTFILES" "$BACKUP/dotfiles"
  warn "$DOTFILES existed but was not a Git repository; moved to $BACKUP/dotfiles"
  git clone "$REPO_URL" "$DOTFILES"
else
  git clone "$REPO_URL" "$DOTFILES"
  ok "repository cloned"
fi

log "6/9 Symbolic links"
for d in "${CONFIG_DIRS[@]}"; do link "$DOTFILES/$d" "$HOME/.config/$d"; done
for pair in "${HOME_FILES[@]}"; do link "$DOTFILES/${pair%%:*}" "$HOME/${pair##*:}"; done
chmod +x "$DOTFILES"/hypr/scripts/*.sh "$DOTFILES"/hypr/hyprlock_scripts/*.sh 2>/dev/null || true
mkdir -p "$HOME/Pictures/wallpaper"
[ -f "$HOME/Pictures/wallpaper/windows.jpeg" ] \
  || warn "place the lock-screen image at ~/Pictures/wallpaper/windows.jpeg"
[ -d "$BACKUP" ] && ok "previous files saved to $BACKUP"

log "7/9 Fonts (Maple Mono NF and JetBrainsMono Nerd Font)"
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"
if fc-list : family | grep -q "Maple Mono NF"; then
  ok "Maple Mono NF is already installed"
else
  url="$(github_asset subframe7536/maple-font '/MapleMono-NF\.zip$')"
  [ -n "$url" ] || url="https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF.zip"
  curl -fsSL -o "$TMPDIR_INSTALL/maple.zip" "$url"
  mkdir -p "$FONT_DIR/MapleMono-NF"
  unzip -oq "$TMPDIR_INSTALL/maple.zip" '*.ttf' -d "$FONT_DIR/MapleMono-NF"
  ok "Maple Mono NF installed"
fi
if fc-list : family | grep -q "JetBrainsMono Nerd Font"; then
  ok "JetBrainsMono Nerd Font is already installed"
else
  url="$(github_asset ryanoasis/nerd-fonts '/JetBrainsMono\.tar\.xz$')"
  [ -n "$url" ] || url="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/JetBrainsMono.tar.xz"
  curl -fsSL -o "$TMPDIR_INSTALL/jetbrains.tar.xz" "$url"
  mkdir -p "$FONT_DIR/JetBrainsMonoNerd"
  tar -xJf "$TMPDIR_INSTALL/jetbrains.tar.xz" -C "$FONT_DIR/JetBrainsMonoNerd" --wildcards '*.ttf'
  ok "JetBrainsMono Nerd Font installed"
fi
fc-cache -f "$FONT_DIR" >/dev/null

log "8/9 Rust (rustup) and awww (wallpaper)"
if [ ! -x "$HOME/.cargo/bin/rustup" ]; then
  # official installer; --no-modify-path because .bashrc/.profile already source ~/.cargo/env
  curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal
  ok "Rust installed"
fi
# shellcheck disable=SC1091
. "$HOME/.cargo/env"
rustup update stable >/dev/null 2>&1 || warn "could not update Rust"
ok "$(rustc --version)"

if [ -x "$HOME/.cargo/bin/awww" ] && [ -x "$HOME/.cargo/bin/awww-daemon" ]; then
  ok "awww is already installed"
else
  # Codeberg sometimes returns 5xx errors: retry a few times before giving up
  cloned=false
  for attempt in 1 2 3; do
    rm -rf "$TMPDIR_INSTALL/awww"
    if git clone --depth 1 https://codeberg.org/LGFae/awww "$TMPDIR_INSTALL/awww"; then
      cloned=true; break
    fi
    [ "$attempt" -lt 3 ] || break
    echo "    attempt $attempt failed; retrying in $((attempt * 10))s..."
    sleep $((attempt * 10))
  done
  # a failed awww build must not stop the remaining steps
  if $cloned && ( cd "$TMPDIR_INSTALL/awww" && cargo build --release ); then
    install -m 755 "$TMPDIR_INSTALL/awww/target/release/awww" \
                   "$TMPDIR_INSTALL/awww/target/release/awww-daemon" "$HOME/.cargo/bin/"
    ok "awww installed in ~/.cargo/bin"
  else
    warn "could not install awww (is Codeberg unavailable?). Run the script again later."
  fi
fi

log "9/9 Flatpak (pwvucontrol) and audio services"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
for app in "${FLATPAK_APPS[@]}"; do
  if flatpak info "$app" >/dev/null 2>&1; then
    ok "$app is already installed"
  elif sudo flatpak install -y --noninteractive flathub "$app"; then
    ok "$app"
  else
    warn "failed to install Flatpak app $app"
  fi
done
if systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null; then
  ok "PipeWire is active"
else
  warn "could not start PipeWire now; it will start automatically at the next login"
fi

log "Done!"
if [ ${#WARNINGS[@]} -gt 0 ]; then
  echo "    Warnings:"
  for w in "${WARNINGS[@]}"; do echo "      - $w"; done
fi
cat <<'EOF'

    Reboot and log in on TTY1:
    Hyprland starts automatically (see ~/.profile).
EOF
