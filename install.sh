#!/usr/bin/env bash
#  install.sh — installs and configures the full environment (Hyprland + dotfiles)
#  Made for Debian 13 (trixie). Run it as your regular user (NOT as root):
#
#     bash install.sh
#
#  Safe to run multiple times: anything already done is skipped.
#  See DOCUMENTACAO.md for an explanation of each step.
set -euo pipefail

# Settings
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
            "tmux/.tmux.conf:.tmux.conf" "vim/.vimrc:.vimrc")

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

# Helper functions
log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '    \033[1;33m!\033[0m %s\n' "$*"; WARNINGS+=("$*"); }
die()  { printf '\n\033[1;31mERRO: %s\033[0m\n' "$*" >&2; exit 1; }
WARNINGS=()

# Creates a symlink; if something already exists at the destination, moves it to the backup
link() {
  local src="$1" dst="$2"
  [ -e "$src" ] || { warn "não existe no repositório: $src"; return; }
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    ok "já linkado: $dst"; return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mkdir -p "$BACKUP/$(dirname "${dst#"$HOME"/}")"
    mv "$dst" "$BACKUP/${dst#"$HOME"/}"
    ok "backup: $dst -> $BACKUP/${dst#"$HOME"/}"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  ok "link: $dst -> $src"
}

# URL of the latest GitHub release asset that matches a pattern
github_asset() {
  curl -fsSL "https://api.github.com/repos/$1/releases/latest" \
    | grep -oE '"browser_download_url": *"[^"]+"' | cut -d'"' -f4 \
    | grep -E "$2" | head -1
}

# Pre-flight checks
log "Verificando o sistema"
[ "$(id -u)" -ne 0 ] || die "não rode como root. Rode como seu usuário: bash install.sh"
. /etc/os-release
[ "${ID:-}" = "debian" ] || die "este script é para Debian (detectado: ${ID:-desconhecido})"
CODENAME="${VERSION_CODENAME:-trixie}"
[ "$CODENAME" = "trixie" ] || warn "feito para Debian 13 (trixie); detectado: $CODENAME"
command -v sudo >/dev/null || die "sudo não instalado. Como root: apt install sudo && usermod -aG sudo $USER"
ok "Debian $CODENAME, usuário $USER"

echo "    O script vai pedir sua senha do sudo uma vez."
sudo -v
# keep sudo alive while the script runs
( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
SUDO_KEEPALIVE=$!
TMPDIR_INSTALL="$(mktemp -d)"
trap 'kill "$SUDO_KEEPALIVE" 2>/dev/null; rm -rf "$TMPDIR_INSTALL"' EXIT

# Step 1: backports repository
log "1/9 Repositório backports"
if grep -rqs "${CODENAME}-backports" /etc/apt/sources.list /etc/apt/sources.list.d/; then
  ok "backports já configurado"
else
  sudo tee /etc/apt/sources.list.d/debian-backports.sources >/dev/null <<EOF
Types: deb
URIs: http://deb.debian.org/debian
Suites: ${CODENAME}-backports
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
EOF
  ok "backports adicionado"
fi

# Step 2: Debian packages
log "2/9 Instalando pacotes do Debian (pode demorar)"
sudo apt-get update
# Install everything in a single transaction, preferring backports when available.
# Hyprland from backports pulls newer libraries (libpipewire, libxkbcommon...);
# installing the rest separately from the main repo causes version conflicts.
sudo apt-get install -y -t "${CODENAME}-backports" "${APT_PACKAGES[@]}" "${BACKPORTS_PACKAGES[@]}"
ok "pacotes instalados"

# Step 3: VS Code and DBeaver
log "3/9 VS Code e DBeaver (repositórios oficiais)"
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
  ok "repositório do VS Code adicionado"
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
  ok "repositório do DBeaver adicionado"
fi
sudo apt-get update
sudo apt-get install -y code dbeaver-ce
ok "VS Code e DBeaver instalados"

# Step 4: timezone and keyboard
log "4/9 Fuso horário ($TIMEZONE) e teclado ($KB_LAYOUT $KB_VARIANT)"
sudo timedatectl set-timezone "$TIMEZONE"
ok "fuso: $(timedatectl show -p Timezone --value)"
# Note: the hardware clock (RTC) is intentionally NOT changed, because of dual boot with Windows.
sudo localectl set-x11-keymap "$KB_LAYOUT" "$KB_MODEL" "$KB_VARIANT"
# also apply the layout to the console (TTY)
sudo sed -i -e "s/^XKBLAYOUT=.*/XKBLAYOUT=\"$KB_LAYOUT\"/" \
            -e "s/^XKBVARIANT=.*/XKBVARIANT=\"$KB_VARIANT\"/" \
            -e "s/^XKBMODEL=.*/XKBMODEL=\"$KB_MODEL\"/" /etc/default/keyboard
ok "teclado: $(grep -E '^XKB(LAYOUT|VARIANT)' /etc/default/keyboard | tr '\n' ' ')"

# Step 5: dotfiles repository
log "5/9 Repositório de dotfiles em $DOTFILES"
if [ -d "$DOTFILES/.git" ]; then
  if git -C "$DOTFILES" pull --ff-only; then
    ok "repositório atualizado"
  else
    warn "não consegui atualizar $DOTFILES (alterações locais?). Segui com a versão atual."
  fi
elif [ -e "$DOTFILES" ]; then
  mkdir -p "$BACKUP"; mv "$DOTFILES" "$BACKUP/dotfiles"
  warn "$DOTFILES existia e não era um repositório git; movido para $BACKUP/dotfiles"
  git clone "$REPO_URL" "$DOTFILES"
else
  git clone "$REPO_URL" "$DOTFILES"
  ok "repositório clonado"
fi

# Step 6: symlinks
log "6/9 Links simbólicos"
for d in "${CONFIG_DIRS[@]}"; do link "$DOTFILES/$d" "$HOME/.config/$d"; done
for pair in "${HOME_FILES[@]}"; do link "$DOTFILES/${pair%%:*}" "$HOME/${pair##*:}"; done
chmod +x "$DOTFILES"/hypr/scripts/*.sh "$DOTFILES"/hypr/hyprlock_scripts/*.sh 2>/dev/null || true
mkdir -p "$HOME/Pictures/wallpaper"
[ -f "$HOME/Pictures/wallpaper/windows.jpeg" ] \
  || warn "coloque a imagem da tela de bloqueio em ~/Pictures/wallpaper/windows.jpeg"
[ -d "$BACKUP" ] && ok "arquivos antigos salvos em $BACKUP"

# Step 7: fonts
log "7/9 Fontes (Maple Mono NF e JetBrainsMono Nerd Font)"
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"
if fc-list : family | grep -q "Maple Mono NF"; then
  ok "Maple Mono NF já instalada"
else
  url="$(github_asset subframe7536/maple-font '/MapleMono-NF\.zip$')"
  [ -n "$url" ] || url="https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF.zip"
  curl -fsSL -o "$TMPDIR_INSTALL/maple.zip" "$url"
  mkdir -p "$FONT_DIR/MapleMono-NF"
  unzip -oq "$TMPDIR_INSTALL/maple.zip" '*.ttf' -d "$FONT_DIR/MapleMono-NF"
  ok "Maple Mono NF instalada"
fi
if fc-list : family | grep -q "JetBrainsMono Nerd Font"; then
  ok "JetBrainsMono Nerd Font já instalada"
else
  url="$(github_asset ryanoasis/nerd-fonts '/JetBrainsMono\.tar\.xz$')"
  [ -n "$url" ] || url="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/JetBrainsMono.tar.xz"
  curl -fsSL -o "$TMPDIR_INSTALL/jetbrains.tar.xz" "$url"
  mkdir -p "$FONT_DIR/JetBrainsMonoNerd"
  tar -xJf "$TMPDIR_INSTALL/jetbrains.tar.xz" -C "$FONT_DIR/JetBrainsMonoNerd" --wildcards '*.ttf'
  ok "JetBrainsMono Nerd Font instalada"
fi
fc-cache -f "$FONT_DIR" >/dev/null

# Step 8: Rust and awww
log "8/9 Rust (rustup) e awww (wallpaper)"
if [ ! -x "$HOME/.cargo/bin/rustup" ]; then
  # official installer; --no-modify-path because .bashrc/.profile already source ~/.cargo/env
  curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal
  ok "Rust instalado"
fi
# shellcheck disable=SC1091
. "$HOME/.cargo/env"
rustup update stable >/dev/null 2>&1 || warn "não consegui atualizar o Rust"
ok "$(rustc --version)"

if [ -x "$HOME/.cargo/bin/awww" ] && [ -x "$HOME/.cargo/bin/awww-daemon" ]; then
  ok "awww já instalado"
else
  # Codeberg sometimes returns 5xx errors: retry a few times before giving up
  cloned=false
  for attempt in 1 2 3; do
    rm -rf "$TMPDIR_INSTALL/awww"
    if git clone --depth 1 https://codeberg.org/LGFae/awww "$TMPDIR_INSTALL/awww"; then
      cloned=true; break
    fi
    [ "$attempt" -lt 3 ] || break
    echo "    tentativa $attempt falhou; tentando de novo em $((attempt * 10))s..."
    sleep $((attempt * 10))
  done
  # a failed awww build must not stop the remaining steps
  if $cloned && ( cd "$TMPDIR_INSTALL/awww" && cargo build --release ); then
    install -m 755 "$TMPDIR_INSTALL/awww/target/release/awww" \
                   "$TMPDIR_INSTALL/awww/target/release/awww-daemon" "$HOME/.cargo/bin/"
    ok "awww instalado em ~/.cargo/bin"
  else
    warn "não consegui instalar o awww (Codeberg fora do ar?). Rode o script de novo mais tarde."
  fi
fi

# Step 9: Flatpak and services
log "9/9 Flatpak (pwvucontrol) e serviços de áudio"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
for app in "${FLATPAK_APPS[@]}"; do
  if flatpak info "$app" >/dev/null 2>&1; then
    ok "$app já instalado"
  elif sudo flatpak install -y --noninteractive flathub "$app"; then
    ok "$app"
  else
    warn "falha ao instalar o flatpak $app"
  fi
done
if systemctl --user enable --now pipewire pipewire-pulse wireplumber 2>/dev/null; then
  ok "PipeWire ativo"
else
  warn "não consegui ativar o PipeWire agora; ele inicia sozinho no próximo login"
fi

# Summary
log "Pronto!"
if [ ${#WARNINGS[@]} -gt 0 ]; then
  echo "    Avisos:"
  for w in "${WARNINGS[@]}"; do echo "      - $w"; done
fi
cat <<'EOF'

    Reinicie a máquina e faça login no TTY1:
    o Hyprland abre automaticamente (ver ~/.profile).
EOF
