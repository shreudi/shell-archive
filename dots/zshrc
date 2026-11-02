################## ZSH Settings ###################

export PATH="$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH"
if [[ -d /usr/share/oh-my-zsh ]]; then
    export ZSH="/usr/share/oh-my-zsh"
else
    export ZSH="$HOME/.oh-my-zsh"
fi
export ZSH_CUSTOM="$ZSH/custom"
export TERMINAL="${TERMINAL:-foot}"

plugins=(
    git
    sudo
    archlinux
)

######### Theming and Auto completion ##########
ZSH_THEME="robbyrussell"

source $ZSH/oh-my-zsh.sh

# Load plugins from system path (pacman: /usr/share/zsh/plugins/)
[[ -r /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Terminal color sequences
cat ~/.cache/matugen/sequences.txt 2>/dev/null

# Uncomment the following line if pasting URLs and other text is messed up.
DISABLE_MAGIC_FUNCTIONS="true"


################### APP CONFIG ###################

############ FZF SETUP ##############
if command -v fzf >/dev/null; then
  source <(fzf --zsh)
fi

# Styles
export FZF_DEFAULT_OPTS="--height 40% --layout=reverse --border --info=inline --color=16"
export FZF_CTRL_T_OPTS="--preview '[ -d {} ] && ls -C {} | head -20 || cat {} | head -100'"

####### Yazi Set-up #######
export YAZI_CONFIG_HOME="$HOME/.config/yazi"

# Yazi function
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

####### Zoxide Set-up #######
eval "$(zoxide init zsh --cmd cd)"
# Hook fzf previews into zoxide
export _ZO_FZF_OPTS="--height 40% --layout=reverse --border"


################ ALIASES ###################

# With eza
alias l='eza --icons --group-directories-first'
alias la='eza -a --icons --group-directories-first'
alias ll='eza -lah --icons --git'
alias lt='eza --tree --icons'

# Reload alias
alias rel='source ~/.zshrc'

# Edit profile alias
alias ep='$EDITOR ~/.zshrc'

# Alias for git
alias ga='git add .'
alias gs='git status'
alias gp='git push'
alias grm='git rm -rf --cached .'
alias gcom='git commit -m'
alias gcomam='git commit --amend --no-edit'
alias gundo='git reset --soft HEAD~1'
alias gclean='git clean -fdx'
alias glog='git log --graph --oneline --decorate'
alias lg='lazygit'

##### START UPS ASCII #####
welcome_banner() {
    if [[ $(tput cols) -ge 110 ]] && command -v figlet >/dev/null; then
        local padding="    " banner
        # $( ) drops trailing newlines
        banner=$(figlet -f smslant "Matushell" | sed "s/^/$padding/")
        banner=${banner%"${banner##*[![:space:]]}"}
        printf '\e[36m%s\e[0m\n' "$banner"
    fi
}

# Clear the screen
clear

# Run the Welcome Banner ONLY once per session
if [[ -z "$SESSION_INITIALIZED" ]]; then
    welcome_banner
    export SESSION_INITIALIZED=1
fi

# Run Fastfetch EVERY time (if the window isn't tiny)
if [[ $(tput cols) -ge 90 && "$TERM_PROGRAM" != "vscode" ]]; then
    fastfetch
fi
