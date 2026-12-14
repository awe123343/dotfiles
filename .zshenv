# Skip Ubuntu's global compinit so Zim runs it once after fpath is ready.
skip_global_compinit=1

# Set DEV_DIR locally before loading the optional work environment.
export DEV_DIR="$HOME/Dev"
[[ -r ~/.zshrc.work ]] && source ~/.zshrc.work

export DOTNET_ROOT="$HOME/.local/share/mise/dotnet-root"
export GOPATH="$DEV_DIR/go"
export GOBIN="$GOPATH/bin"

export JAVA_HOME=${JAVA_HOME:-$HOME/.local/share/mise/installs/java/zulu-25}
if [[ $OSTYPE == darwin* ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  [[ -x $JAVA_HOME/bin/java ]] || export JAVA_HOME=/usr/lib/jvm/zulu25
  export PNPM_HOME="$HOME/.local/share/pnpm"
fi

if [[ ! -S $SSH_AUTH_SOCK && -r ~/.keychain/$HOST-sh ]]; then
  source ~/.keychain/$HOST-sh
fi

# Login shells load .zpath from .zprofile, after path_helper on macOS.
if [[ ! -o login ]]; then
  source "${ZDOTDIR:-$HOME}/.zpath"
fi
