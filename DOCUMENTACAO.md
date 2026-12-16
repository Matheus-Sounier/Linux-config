# Documentação dos dotfiles

Este repositório guarda toda a configuração do meu Debian com Hyprland. A ideia é que, em qualquer computador com **Debian 13 (trixie)**, eu rode um script, reinicie e tenha tudo igual à minha máquina pessoal.

## Instalação numa máquina nova

1. Instale o Debian 13 e crie seu usuário com acesso ao `sudo`.
2. Faça login no terminal (TTY) e rode:

```bash
wget -qO install.sh https://raw.githubusercontent.com/Matheus-Sounier/Linux-config/master/install.sh
bash install.sh
```

3. Coloque a imagem da tela de bloqueio em `~/Pictures/wallpaper/windows.jpeg`.
4. Reinicie e faça login no **TTY1**: o Hyprland abre sozinho.

> Não rode como root e não use `curl ... | bash`: baixe o arquivo primeiro e rode com `bash install.sh`. O script pede a senha do sudo uma vez.
> Se `~/dotfiles` já existir, o script só atualiza (`git pull`). Pode rodar quantas vezes quiser: cada etapa verifica antes se já foi feita (repositórios, pacotes, links, fontes, Rust, awww e flatpak) e pula o que já existe.
> Se o download do awww falhar (o Codeberg às vezes fica fora do ar), o script tenta 3 vezes, avisa no final e segue com as outras etapas. É só rodar de novo depois.

## O que o `install.sh` faz

| Etapa | O que acontece |
|---|---|
| Verificações | Confere se é Debian, se não é root e se tem sudo |
| 1. Backports | Ativa o `trixie-backports` (de onde vem o Hyprland novo) se ainda não estiver ativo |
| 2. Pacotes | Instala tudo pelo `apt` numa instalação só, com `-t trixie-backports` (prefere o backports quando houver versão, para não dar conflito com as bibliotecas novas que o Hyprland puxa) |
| 3. VS Code e DBeaver | Adiciona os repositórios oficiais da Microsoft e do DBeaver e instala `code` e `dbeaver-ce` |
| 4. Fuso e teclado | Fuso `America/Manaus`; teclado `br` / `abnt2` no sistema todo (TTY + gráfico) |
| 5. Dotfiles | Clona este repositório em `~/dotfiles` (ou atualiza se já existir) |
| 6. Links | Cria os links simbólicos (tabela abaixo). O que já existir é movido para `~/dotfiles-backup-<data>` |
| 7. Fontes | Baixa a **Maple Mono NF** e a **JetBrainsMono Nerd Font** do GitHub para `~/.local/share/fonts` |
| 8. Rust e awww | Instala o Rust pelo instalador oficial (rustup) e compila o **awww** (wallpaper) em `~/.cargo/bin`. Tenta baixar o awww 3 vezes; se falhar, avisa e segue |
| 9. Flatpak e áudio | Adiciona o Flathub, instala o **pwvucontrol** (se ainda não estiver instalado) e ativa o PipeWire |

### Pacotes instalados

- **Ambiente gráfico:** hyprland, hyprlock, hypridle, xdg-desktop-portal-hyprland (backports), kitty, waybar, wofi, sway-notification-center (swaync), xsettingsd, xdg-desktop-portal-gtk
- **Áudio:** pipewire, pipewire-pulse, wireplumber, pamixer
- **Utilitários:** cliphist, wl-clipboard, brightnessctl, playerctl, grim, slurp, socat, libnotify-bin, jq
- **Programas:** firefox-esr, mpv, qimgv, thunar, tmux, vim, fastfetch, fzf, flatpak, code (VS Code), dbeaver-ce
- **Temas Qt:** qt-style-kvantum, qt5ct, qt6ct
- **Para compilar o awww:** build-essential, pkg-config, libwayland-dev, wayland-protocols, liblz4-dev
- **Base:** git, curl, wget, gpg, ca-certificates, unzip, zip, fontconfig

### Links simbólicos

| No sistema | Aponta para |
|---|---|
| `~/.config/<pasta>` | `~/dotfiles/<pasta>` para: fastfetch, gtk-3.0, gtk-4.0, hypr, kitty, Kvantum, mpv, qimgv, qt5ct, qt6ct, swaync, Thunar, waybar, wofi, xsettingsd |
| `~/.bashrc`, `~/.profile`, `~/.bash_logout` | `~/dotfiles/.bashrc`, `.profile`, `.bash_logout` |
| `~/.tmux.conf` | `~/dotfiles/tmux/.tmux.conf` |
| `~/.vimrc` | `~/dotfiles/vim/.vimrc` |

Como são links, **editar em `~/.config` é o mesmo que editar no repositório**. Para levar a mudança para outras máquinas: `cd ~/dotfiles && git add -A && git commit -m "..." && git push`.

O que **não** é linkado: `wallpaper_anime/` (o script de wallpaper lê direto de `~/dotfiles/wallpaper_anime`), `systemd/` (não é mais usado, ver cliphist abaixo), `reboot.sh` e `README.md`.

## Mudanças feitas nas configurações (dez/2026)

Ao trazer a configuração para a máquina do trabalho, estas correções foram feitas para tudo funcionar em **qualquer máquina e qualquer usuário**:

### Caminhos fixos removidos
A config tinha caminhos com o usuário da máquina pessoal (`/home/sounier/...`), que quebravam em outro usuário.

| Arquivo | Antes | Depois |
|---|---|---|
| `hypr/configs/exec.lua` | `/home/sounier/.cargo/bin/awww-daemon` | `os.getenv("HOME") .. "/.cargo/bin/awww-daemon"` |
| `hypr/configs/exec.lua` | `/home/sounier/dotfiles/hypr/scripts/...` | `os.getenv("HOME") .. "/dotfiles/hypr/scripts/..."` |
| `mpv/mpv.conf` | `/home/sounier/.config/mpv/shaders/...` | `~~/shaders/...` (`~~` = pasta de config do mpv) |
| `qimgv/savedState.conf` | favoritos em `/home/sounier` | removidos (o qimgv recria) |
| `systemd/.../cliphist.service` (link) | `/home/sounier/.config/...` | `../cliphist.service` (relativo) |

### Correções de bugs
- **mpv:** `FSRCNNX\_x2...` e `ewa\_lanczos` tinham `\` sobrando (vindos de copiar de markdown); o shader e o scaler não carregavam.
- **hyprlock:** procurava os scripts em `hypr/hyprlock/`, mas a pasta é `hypr/hyprlock_scripts/`.
- **.bashrc / .profile:** `. "$HOME/.cargo/env"` dava erro se o Rust não estivesse instalado; agora só carrega se existir. Também passou a carregar `~/.local/bin/env` (PATH do `~/.local/bin`, onde ficam `uv`, `claude` etc.).
- **.profile:** as linhas de PATH estavam **depois** do `exec Hyprland`, então nunca rodavam no login; foram movidas para antes. O teste `[ "$XDG_VTNR" -eq 1 ]` dava erro com a variável vazia; virou `${XDG_VTNR:-0}`.
- **.bashrc:** no TTY rodava `sudo loadkeys br-abnt2`, que pedia senha no login; virou `sudo -n` (nunca pede senha). O teclado ABNT2 já é configurado no sistema pelo `install.sh`.

### Fontes
- **kitty:** `font_family Maple Mono Regular 12` lia o `12` como parte do nome. Virou `font_family Maple Mono NF` + `font_size 12`.
- **waybar, swaync, wofi:** pediam `Maple Mono` (nome que não existe na versão NF). Viraram `"Maple Mono NF", "Maple Mono", monospace` (funciona com qualquer uma das duas).

### Clipboard (SUPER + V)
O `exec.lua` gravava o histórico com o **clipman**, mas o atalho `SUPER + V` lia com o **cliphist**, então o histórico ficava vazio. Agora tudo usa o cliphist (mantido, aceita texto e imagens):

```lua
hl.exec_cmd("wl-paste --watch cliphist store")
```

Com isso o serviço do systemd (`systemd/user/cliphist.service`, que dependia de um script `cliphist-daemon.sh` que não existe no repositório) não é mais necessário e não é linkado.

### Waybar
- **Workspaces:** `sway/workspaces` (do Sway, que não uso mais) virou `hyprland/workspaces`. Rolar o mouse usa `hyprctl dispatch workspace e±1`.
- **Volume:** os cliques chamavam `toggle-mute` e `audio-level`, scripts que nunca existiram. Agora usam o `pamixer` direto: clique = mutar, rolar = ±5%. O clique direito abre o **pwvucontrol** (Flatpak).
- **Clima:** o módulo `custom/weather` dependia de um `waybar-wttr` que não existe; foi tirado da barra. A definição continua em `waybar/json/center.json` para ser reativada no futuro (ideia: usar o `wttrbar` com Manaus).
- **Relógio e calendário:** sem mudança. O calendário continua aparecendo ao passar o mouse no horário.

### DBeaver
O atalho `SUPER + I` agora abre `dbeaver-ce` (nome do comando no pacote oficial) ou `dbeaver`, o que existir.

## Teclado e horário

- **Teclado:** `kb_layout = "br"` e `kb_variant = "abnt2"` em `hypr/configs/input.lua`. O `install.sh` também configura o sistema (`/etc/default/keyboard` e `localectl`).
- **Fuso:** `America/Manaus` (UTC−4).
- **Dual boot com Windows:** o relógio da placa-mãe (RTC) fica em **horário local** de propósito, porque é assim que o Windows usa. O script não mexe nisso. O `timedatectl` mostra um aviso sobre isso, que pode ser ignorado.

## Monitores (uma ou duas telas)

O padrão do repositório é **uma tela só** (`hypr/configs/display.lua`, tela do notebook `eDP-1`). Sem configuração extra, o Hyprland detecta monitores externos sozinho, mas pode colocá-los do lado errado.

Para uma máquina com mais telas (ex.: o trabalho, com a segunda tela à **esquerda**), a configuração fica num arquivo **local** que o git ignora: `hypr/configs/display_local.lua`. O `display.lua` carrega esse arquivo **só se ele existir**, então o GitHub continua com a config de uma tela e cada máquina pode ter a sua.

Para configurar numa máquina nova:

1. Veja os monitores conectados: `hyprctl monitors all` (anote a linha `description` de cada um).
2. Crie `~/dotfiles/hypr/configs/display_local.lua` copiando o exemplo comentado do `display.lua`, sem os `--`, e troque as descrições pelas suas.
3. Ajuste `position`: a tela da esquerda fica em `0x0`; a da direita em `<largura da esquerda>x0` (ex.: `1440x0`).
4. Teste sem reiniciar: `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua` deve mostrar `config ok`.

Os monitores são identificados por `desc:` (modelo + número de série), não pela porta (`DP-2`, `DP-3`...), então trocar o cabo de entrada não bagunça a posição.

## Pendências / ideias futuras

- [ ] Colocar `windows.jpeg` em `~/Pictures/wallpaper/` (fundo do hyprlock). Talvez valha colocar essa imagem no repositório e apontar o `hyprlock.conf` para `~/dotfiles/...`.
- [ ] Clima na waybar com `wttrbar` (Manaus, ícone de sol/nuvem/chuva).
- [ ] O atalho da Steam continua em `hypr/configs/key_exec.lua`, mas a Steam não é instalada (máquina de trabalho).
- [ ] `qimgv/savedState.conf` é reescrito pelo próprio qimgv e vai aparecer como modificado no `git status` de vez em quando.
