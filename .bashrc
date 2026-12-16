# Interactive shell setup
case $- in
    *i*) ;;
      *) return;;
esac

if [ "$XDG_SESSION_TYPE" = "wayland" ] && [ -n "$WAYLAND_DISPLAY" ]; then
    alias code='code --enable-features=UseOzonePlatform --ozone-platform=wayland --disable-gpu-sandbox'
    alias firefox='firefox --enable-features=UseOzonePlatform --ozone-platform=wayland'
fi

if [ -f /usr/share/bash-completion/bash_completion ]; then
	. /usr/share/bash-completion/bash_completion
elif [ -f /etc/bash_completion ]; then
	. /etc/bash_completion
fi

export PATH="$HOME/.cargo/bin:$PATH"

# History and prompt
export HISTCONTROL=erasedups:ignoredups:ignorespace
export HISTSIZE=50000
export HISTFILESIZE=100000
shopt -s histappend
# Share history across tabs: save each command right away, load new ones from other tabs
PROMPT_COMMAND="history -a; history -n${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
shopt -s checkwinsize
shopt -s globstar

case "$TERM" in
    (xterm-color|*-256color|screen-256color|tmux-256color|kitty*) color_prompt=yes;;
esac

if [ "$color_prompt" = yes ]; then
    if command -v git >/dev/null 2>&1; then
        PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[33m\]$(git branch 2>/dev/null | grep "^*" | colrm 1 2 | sed "s/.*/(&)/")\[\033[00m\]\$ '
    else
        PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
    fi
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt

case "$TERM" in
    (term*|rxvt*|kitty*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
esac

# Aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

alias ll='ls -la --color=auto'
alias la='ls -A --color=auto'
alias l='ls -CF --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

export NNN_PLUG='x:aunpack $nnn'

alias df='df -h'
alias free='free -h'
alias ports='ss -tuln'
alias psg='ps aux | grep -v grep | grep -i'
alias h='history | tail -20'
alias serve='python3 -m http.server 8000'
alias weather='curl wttr.in'

alias jsonpp='python3 -m json.tool'
alias urldecode='python3 -c "import sys, urllib.parse as ul; print(ul.unquote_plus(sys.argv[1]))"'
alias urlencode='python3 -c "import sys, urllib.parse as ul; print(ul.quote_plus(sys.argv[1]))"'

if [ "$TERM" = "xterm-kitty" ]; then
    alias icat='kitty +kitten icat'
    alias kdiff='kitty +kitten diff'
    alias clipboard='kitty +kitten clipboard'
fi

# Helpers
mkcd() {
    mkdir -p "$1" && cd "$1"
}

backup() {
    cp "$1" "$1.bak.$(date +%Y%m%d_%H%M%S)"
    echo "Backup created: $1.bak.$(date +%Y%m%d_%H%M%S)"
}

extract() {
    if [ -f "$1" ]; then
        case $1 in
            *.tar.bz2)   tar xjf "$1"     ;;
            *.tar.gz)    tar xzf "$1"     ;;
            *.bz2)       bunzip2 "$1"     ;;
            *.rar)       unrar e "$1"     ;;
            *.gz)        gunzip "$1"      ;;
            *.tar)       tar xf "$1"      ;;
            *.tbz2)      tar xjf "$1"     ;;
            *.tgz)       tar xzf "$1"     ;;
            *.zip)       unzip "$1"       ;;
            *.Z)         uncompress "$1"  ;;
            *.7z)        7z x "$1"        ;;
            *)           echo "'$1' cannot be extracted via extract()" ;;
        esac
    else
        echo "'$1' is not a valid file"
    fi
}

psgrep() {
    ps aux | head -1
    ps aux | grep -i "$1" | grep -v grep
}

# Completions
if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

if ! shopt -oq posix; then
    if [ -f /usr/share/bash-completion/bash_completion ]; then
        . /usr/share/bash-completion/bash_completion
    elif [ -f /etc/bash_completion ]; then
        . /etc/bash_completion
    fi
fi

if [ -f /usr/share/bash-completion/completions/git ]; then
    . /usr/share/bash-completion/completions/git
fi

# Set the Brazilian keyboard layout on a real TTY
if [ "$TERM" = "linux" ]; then
    sudo -n loadkeys br-abnt2 2>/dev/null || true
fi

# Hyprland workspace helper
hypr_move_to() {
    case "$1" in
        code|1) hyprctl dispatch movetoworkspace 1 ;;
        term|2) hyprctl dispatch movetoworkspace 2 ;;
        web|3)  hyprctl dispatch movetoworkspace 3 ;;
        db|4)   hyprctl dispatch movetoworkspace 4 ;;
        docs|5) hyprctl dispatch movetoworkspace 5 ;;
        git|6)  hyprctl dispatch movetoworkspace 6 ;;
        *) echo "Uso: hypr_move_to [1|2|3|4|5|6]" ;;
    esac
}
alias swmv='hypr_move_to'

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

[ -f ~/.fzf.bash ] && source ~/.fzf.bash
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"
