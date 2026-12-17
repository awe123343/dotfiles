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

# Register Homebrew completions before Zim runs compinit.
if (( $+commands[brew] )); then
  fpath=("${commands[brew]:h:h}/share/zsh/site-functions"(N-/) $fpath)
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

# Completions/init cache directory
ZSH_COMPLETIONS_CACHE="$HOME/.cache/zsh/completions"
ZSH_SITE_FUNCTIONS="$ZSH_COMPLETIONS_CACHE/site-functions"
[[ -d "$ZSH_SITE_FUNCTIONS" ]] || mkdir -p "$ZSH_SITE_FUNCTIONS"
fpath=("$ZSH_SITE_FUNCTIONS" $fpath)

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
# - Init caches are keyed by tool name only, not binary identity or settings baked
#   in at generation time (e.g. zoxide's _ZO_* vars); a mismatch lasts until
#   the background refresh rewrites the cache for the next shell.

# Regenerate cache file $1 from command $2... in the background. Each run
# writes its own temp file; only non-empty output replaces the cache. Fully
# detached, so callers capturing `zsh -ic` output don't wait on it.
function _zcache_refresh() {
  local f=$1; shift
  {
    local t
    t=$(mktemp "${f:h}/.${f:t}.XXXXXX") || exit
    "$@" >| $t && [[ -s $t ]] && mv -f $t $f || rm -f $t
  } </dev/null >/dev/null 2>&1 &|
}

# Zim scans fpath before deferred generators run. Register new files once ready.
autoload -Uz add-zsh-hook
typeset -ga _zcache_pending
function _zcache_load_pending() {
  local f
  local -a header
  for f in "${_zcache_pending[@]}"; do
    [[ -s $f ]] || continue
    if [[ ${f:t} == _* ]]; then
      read -rA header < "$f"
      compdef -a "${f:t}" "${header[@]:1}" || continue
    else
      source "$f" || continue
    fi
    _zcache_pending=(${_zcache_pending:#$f})
  done
  (( $#_zcache_pending )) || add-zsh-hook -d precmd _zcache_load_pending
}

function _zcache_wait() {
  _zcache_pending+=("$1")
  add-zsh-hook precmd _zcache_load_pending
}

function _zcache() {
  (( $+commands[$1] )) || return
  local f="$ZSH_COMPLETIONS_CACHE/init_$1"
  if [[ -s $f ]]; then
    source "$f"
  else
    _zcache_wait "$f"
  fi
  _zcache_refresh "$f" command "$@"
}

# compinit needs #compdef on line one. Store the fingerprint on line two.
function _zcache_generate() {
  local stamp=$1 script
  shift
  script=$(command "$@") || return
  [[ $script == '#compdef '*$'\n'* ]] || return 1
  print -rl -- "${script%%$'\n'*}" "$stamp" "${script#*$'\n'}"
  # Some pnpm generators only register the handler on first Tab.
  if [[ $1 == pnpm && $script != *'_pnpm_completion "$@"'* ]]; then
    print -r -- '_pnpm_completion "$@"'
  fi
}

function _zcache_completion() {
  (( $+commands[$1] )) || return 0
  local f="$ZSH_SITE_FUNCTIONS/_$1" header cached
  [[ -s $f && ${_comps[$1]} == _$1 ]] || _zcache_wait "$f"

  # Resolve versioned symlinks and detect in-place upgrades without running --version.
  local exe=${commands[$1]:A}
  local -A info
  zmodload -F zsh/stat b:zstat
  zstat -H info -- "$exe" || return
  local stamp="# ${(qqqq)exe} $info[inode] $info[mtime] $info[size]"
  if [[ -s $f ]]; then
    {
      IFS= read -r header
      IFS= read -r cached
    } < "$f"
  fi
  [[ $cached == "$stamp" ]] || _zcache_refresh "$f" _zcache_generate "$stamp" "$@"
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

# The OMZ kubectl plugin refreshes _kubectl here in the background.
typeset -g ZSH_CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-zsh"
[[ -d "$ZSH_CACHE_DIR/completions" ]] || mkdir -p "$ZSH_CACHE_DIR/completions"

fpath=("$HOME/.local/share/zsh/site-functions"(N-/) $fpath)
source ${ZIM_HOME}/init.zsh
unfunction git
_zcache_refresh $ZSH_COMPLETIONS_CACHE/git_version command git version

# OMZ rewrites _kubectl on every launch. Register it after Zim scans mtimes
# so the refresh doesn't invalidate the entire completion dump.
if (( $+commands[kubectl] && $+functions[compdef] )); then
  fpath=("$ZSH_CACHE_DIR/completions" $fpath)
  compdef -a _kubectl kubectl
fi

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

# Skip shellenv when inherited paths match the active brew and its symlink target.
if (( $+commands[brew] )) &&
    [[ $HOMEBREW_PREFIX != ${commands[brew]:h:h} ||
       $HOMEBREW_CELLAR != "$HOMEBREW_PREFIX/Cellar" ||
       ! $HOMEBREW_REPOSITORY -ef ${commands[brew]:A:h:h} ]]; then
  function _setup_brew() {
    # Keep the search order established by .zpath and Zim.
    local -x PATH=$PATH FPATH=$FPATH
    eval "$("$1" shellenv zsh)"
  }
  zsh-defer _setup_brew "$commands[brew]"
fi

# fzf keybindings and completion (deferred)
zsh-defer _zcache fzf --zsh

# zoxide (deferred)
zsh-defer _zcache zoxide init zsh

zsh-defer _zcache_completion pnpm completion zsh
zsh-defer _zcache_completion uv generate-shell-completion zsh
zsh-defer _zcache_completion uvx --generate-shell-completion zsh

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

function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}

# OrbStack (deferred)
[[ -r ~/.orbstack/shell/init.zsh ]] && zsh-defer source ~/.orbstack/shell/init.zsh

# Activate last so earlier deferred tasks don't trigger mise's precmd hook.
if (( $+commands[mise] )); then
  function _setup_mise() {
    eval "$(mise activate zsh)"
    source "${ZDOTDIR:-$HOME}/.zsh-completions"
  }
  zsh-defer +m _setup_mise
fi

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
