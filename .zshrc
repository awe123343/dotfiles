if [[ -t 0 && ! -S $SSH_AUTH_SOCK ]] && (( $+commands[keychain] )); then
  eval "$(keychain --eval --quiet id_rsa)"
fi

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# ============================================================================
# Zim Framework
# ============================================================================

ZIM_HOME=${ZDOTDIR:-${HOME}}/.zim

# Use emacs keybindings (must be before zim init)
bindkey -e

# Homebrew (must be before zim init for plugins to find commands)
if [[ -f /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Download zimfw plugin manager if missing.
if [[ ! -e ${ZIM_HOME}/zimfw.zsh ]]; then
  curl -fsSL --create-dirs -o ${ZIM_HOME}/zimfw.zsh \
      https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh
fi

# Install missing modules and update ${ZIM_HOME}/init.zsh if missing or outdated.
if [[ ! ${ZIM_HOME}/init.zsh -nt ${ZDOTDIR:-${HOME}}/.zimrc ]]; then
  source ${ZIM_HOME}/zimfw.zsh init -q
fi

# Oh My Zsh plugins loaded through Zim expect this cache root to be defined.
typeset -g ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-zsh"

# Completions/init cache directory
ZSH_COMPLETIONS_CACHE="$HOME/.cache/zsh/completions"
[[ -d "$ZSH_COMPLETIONS_CACHE" ]] || mkdir -p "$ZSH_COMPLETIONS_CACHE"

# Startup init caches. Avoids exec'ing Homebrew (ad-hoc signed) binaries on
# the startup path: when their Gatekeeper verdict isn't cached, syspolicyd
# blocks exec on an online notarization lookup, which hangs new shells on
# slow networks.
#
# Known limits (accepted):
# - A refresh that fails on a cold cache (generator error, unwritable cache
#   dir) isn't retried; the tool loads from the next shell that succeeds.
# - A cache published while idle at the first prompt loads at the next
#   prompt, not immediately.
# - Caches are keyed by tool name only, not binary identity or settings baked
#   in at generation time (e.g. zoxide's _ZO_* vars); a mismatch lasts until
#   the background refresh rewrites the cache for the next shell.

# Regenerate cache file $1 from command $2... in the background. Each run
# writes its own temp file; only non-empty output replaces the cache. Fully
# detached, so callers capturing `zsh -ic` output don't wait on it.
function _zcache_refresh() {
  local f=$1; shift
  {
    local t
    t=$(mktemp "$f.XXXXXX") || exit
    "$@" >| $t && [[ -s $t ]] && mv -f $t $f || rm -f $t
  } </dev/null >/dev/null 2>&1 &|
}

# Tools whose cache was cold at startup; loaded at a later prompt once the
# background refresh has published their cache.
autoload -Uz add-zsh-hook
typeset -ga _zcache_pending
function _zcache_load_pending() {
  local n f
  for n in $_zcache_pending; do
    f="$ZSH_COMPLETIONS_CACHE/init_$n"
    [[ -s $f ]] && source $f && _zcache_pending=(${_zcache_pending:#$n})
  done
  (( $#_zcache_pending )) || add-zsh-hook -d precmd _zcache_load_pending
}

# Source tool $1's cached init output, refresh it in the background. A cold
# cache never blocks: the tool loads at the first prompt after it's ready.
function _zcache() {
  (( $+commands[$1] )) || return
  local f="$ZSH_COMPLETIONS_CACHE/init_$1"
  if [[ -s $f ]]; then
    source $f
  else
    _zcache_pending+=($1)
    add-zsh-hook precmd _zcache_load_pending
  fi
  _zcache_refresh $f command "$@"
}

# omz git plugin runs `git version` while loading; answer it from cache.
# Known limit: empty on a cold cache, so omz assumes a modern git for that
# one shell (fine for Homebrew git).
function git() {
  if [[ $1 == version ]]; then
    [[ -s $ZSH_COMPLETIONS_CACHE/git_version ]] && print -r -- "$(<$ZSH_COMPLETIONS_CACHE/git_version)"
  else
    command git "$@"
  fi
}

# Initialize modules.
source ${ZIM_HOME}/init.zsh
unfunction git
_zcache_refresh $ZSH_COMPLETIONS_CACHE/git_version command git version

# History settings (Override Zim defaults)
HISTSIZE=1000000
SAVEHIST=1000000

## History command configuration
setopt extended_history       # record timestamp of command in HISTFILE
setopt hist_expire_dups_first # delete duplicates first when HISTFILE size exceeds HISTSIZE
setopt hist_ignore_dups       # ignore duplicated commands history list
setopt hist_ignore_space      # ignore commands that start with space
setopt hist_verify            # show command with history expansion to user before running it
setopt share_history          # share command history data

setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt HIST_SAVE_NO_DUPS
unsetopt HIST_REDUCE_BLANKS

# ============================================================================
# Environment Variables
# ============================================================================

export DEV_DIR="$HOME/Dev"

# export DOTNET_ROOT=$HOME/.dotnet
export DOTNET_ROOT=/usr/local/share/dotnet
export PATH=$PATH:$DOTNET_ROOT:$HOME/.dotnet/tools/:$DOTNET_ROOT/tools

export LANG="en_US.UTF-8"
export KUBE_EDITOR="nvim"
export EDITOR="nvim" # Used by oh-my-tmux
# FZF
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
export FZF_DEFAULT_OPTS=" \
--tmux \
--height 50% \
--reverse \
--border \
--bind '?:toggle-preview' \
--preview-window=right:50%"

export FZF_CTRL_T_OPTS=" \
--preview 'bat \
  --color=always \
  --style=numbers \
  --line-range :500 {} 2>/dev/null || cat {}'"

export FZF_ALT_C_OPTS=" \
--preview 'eza \
  --tree \
  --color=always \
  --icons {} 2>/dev/null || ls -la {}'"

# fzf keybindings and completion (deferred)
zsh-defer _zcache fzf --zsh

# Ruby
if [ -d "/opt/homebrew/opt/ruby/bin" ]; then
  export PATH=/opt/homebrew/opt/ruby/bin:$PATH
  # Gem bin dir without exec'ing gem: $GEM_HOME, else Homebrew Ruby's ABI dir.
  # Known limit: ignores gemrc `gemhome`; :a doesn't resolve symlinks before
  # collapsing "..", unlike RubyGems.
  () { path=(${${GEM_HOME:-/opt/homebrew/lib/ruby/gems/$1}:a}/bin $path) } /opt/homebrew/opt/ruby/lib/ruby/[0-9]*(N[-1]:t)
  export LDFLAGS="-L/opt/homebrew/opt/ruby/lib"
  export CPPFLAGS="-I/opt/homebrew/opt/ruby/include"
fi

export PATH=/Applications/Ghostty.app/Contents/MacOS:$PATH
export PATH="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS:$PATH"
export PATH=/Applications/IntelliJ\ IDEA.app/Contents/MacOS:$PATH
# Added by Antigravity
export PATH="$HOME/.antigravity/antigravity/bin:$PATH"
# Added by Toolbox App
export PATH="$PATH:$HOME/Library/Application Support/JetBrains/Toolbox/scripts"

# Java
export JAVA_HOME=/Library/Java/JavaVirtualMachines/zulu-25.jdk/Contents/Home
export PATH=$JAVA_HOME/bin:$PATH

export PATH="$PATH:$HOME/Library/Application Support/Coursier/bin"

# Go
export GOPATH="$DEV_DIR/go"
export GOBIN="$GOPATH/bin"
export PATH="$GOPATH/bin:$PATH"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end

# flutter
export PATH="$DEV_DIR/flutter/bin:$PATH"


# Rust/Cargo
. "$HOME/.cargo/env"

# uv
. "$HOME/.local/bin/env"

# fnm (env deferred, completions cached)
function _setup_fnm() {
  # Completions: source cache, regenerate in background
  [[ -f "$ZSH_COMPLETIONS_CACHE/_fnm" ]] && source "$ZSH_COMPLETIONS_CACHE/_fnm"
  _zcache_refresh "$ZSH_COMPLETIONS_CACHE/_fnm" command fnm completions --shell zsh
  # Env: must eval each time (node version can change)
  # Known limit: this execs fnm in every shell (it creates a per-shell
  # multishell link and applies the cwd's version file), so a cold Gatekeeper
  # verdict for fnm still blocks input once after a reboot or fnm upgrade.
  eval "$(fnm env --use-on-cd --version-file-strategy recursive --shell zsh)"
  # fnm never removes its per-shell multishell links (unmerged upstream fixes:
  # Schniz/fnm#865, #1480). They pile up but are harmless; clear old ones by
  # hand when needed (a shell open longer than that loses node until `fnm use`):
  #   fd -t l --changed-before 7d . ~/.local/state/fnm_multishells -X rm
}
(( $+commands[fnm] )) && zsh-defer _setup_fnm

# zoxide (deferred)
zsh-defer _zcache zoxide init zsh

# uv/uvx (completions cached, regenerate in background)
function _setup_uv() {
  [[ -f "$ZSH_COMPLETIONS_CACHE/_uv" ]] && source "$ZSH_COMPLETIONS_CACHE/_uv"
  [[ -f "$ZSH_COMPLETIONS_CACHE/_uvx" ]] && source "$ZSH_COMPLETIONS_CACHE/_uvx"
  _zcache_refresh "$ZSH_COMPLETIONS_CACHE/_uv" command uv generate-shell-completion zsh
  _zcache_refresh "$ZSH_COMPLETIONS_CACHE/_uvx" command uvx --generate-shell-completion zsh
}
(( $+commands[uv] )) && zsh-defer _setup_uv

# ============================================================================
# Aliases & Configuration
# ============================================================================

alias vi='nvim'
alias vim='nvim'
alias cls='clear'
alias ssh='TERM=${TERM/xterm-ghostty/xterm-256color} ssh'
alias mosh='TERM=${TERM/xterm-ghostty/xterm-256color} mosh'
alias w1='watch -n 1 '
alias aria2='aria2c --conf-path=$HOME/.aria2/aria2.conf -D'
alias dl='aria2c --conf-path=$HOME/.aria2/aria2.conf --enable-rpc=false --input-file="" --save-session=""'
alias dlg='gopeed -C 64 -D $HOME/Downloads'

alias ls='eza'
_eza_opts="\
--icons \
--group-directories-first \
--sort=name \
--time-style=long-iso \
--hyperlink=auto"
alias l="eza -lg $_eza_opts"
alias la="eza -alg $_eza_opts"
alias lt="eza -lg $_eza_opts --tree --level=2"

_lsd_opts="\
--group-directories-first \
--hyperlink=auto"
alias lc="lsd -l $_lsd_opts"
alias lca="lsd -Al $_lsd_opts"
alias lct="lsd --tree --depth=2 $_lsd_opts"

alias pre-commit='prek'

# Powerlevel10k (legacy p9k config, overridden by ~/.p10k.zsh if exists)
POWERLEVEL9K_MODE="nerdfont-complete"
POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(os_icon ssh dir vcs status newline)
POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(pyenv command_execution_time time)

[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=10'

# Google Cloud SDK
if [ -f "$DEV_DIR/google-cloud-sdk/path.zsh.inc" ]; then
  . "$DEV_DIR/google-cloud-sdk/path.zsh.inc"
fi
# gcloud completion (deferred - slow)
if [ -f "$DEV_DIR/google-cloud-sdk/completion.zsh.inc" ]; then
  zsh-defer . "$DEV_DIR/google-cloud-sdk/completion.zsh.inc"
fi

function jdk() {
  version=$1
  export JAVA_HOME=$(/usr/libexec/java_home -v"$version");
  export PATH=$JAVA_HOME/bin:$PATH
}

function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}

# OrbStack (deferred)
zsh-defer source ~/.orbstack/shell/init.zsh 2>/dev/null || :

# ============================================================================
# Key Bindings
# ============================================================================

bindkey "^U" backward-kill-line
# Fix accidental Ctrl/Shift + Enter
bindkey '\e[27;2;13~' accept-line  # Shift+Enter
bindkey '\e[27;5;13~' accept-line  # Ctrl+Enter
bindkey '\e[27;6;13~' accept-line  # Ctrl+Shift+Enter
bindkey '\e[109;5u' accept-line    # Ctrl+m

# History search based on prefix (Up/Down arrows)
# Plugin: zsh-history-substring-search
# These must be bound AFTER the plugin is loaded (which happens in ~/.zimrc)
# Fix for multiline commands: check if the buffer has newlines.
# If so, use default up-line behavior to navigate within the multiline buffer.
if [[ -n "${terminfo[kcuu1]}" ]]; then
  bindkey "${terminfo[kcuu1]}" history-substring-search-up
fi
if [[ -n "${terminfo[kcud1]}" ]]; then
  bindkey "${terminfo[kcud1]}" history-substring-search-down
fi

bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^P' history-substring-search-up
bindkey '^N' history-substring-search-down
bindkey -M vicmd 'k' history-substring-search-up
bindkey -M vicmd 'j' history-substring-search-down

# Set HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE to eliminate duplicates
HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1

# Make Ctrl+W stop at special chars (like bash/oh-my-zsh)
WORDCHARS=''

# Disable paste highlight (white background)
zle_highlight=('paste:none')
