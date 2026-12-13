# Set DEV_DIR locally before loading the optional TTD environment.
export DEV_DIR="$HOME/Dev"
[[ -r ~/.zshrc.ttd ]] && source ~/.zshrc.ttd

export DOTNET_ROOT=/usr/local/share/dotnet
export GOPATH="$DEV_DIR/go"
export GOBIN="$GOPATH/bin"

export JAVA_HOME=${JAVA_HOME:-/Library/Java/JavaVirtualMachines/zulu-25.jdk/Contents/Home}
export PNPM_HOME="$HOME/Library/pnpm"
if [[ -d /opt/homebrew/opt/ruby/bin ]]; then
  export LDFLAGS="${LDFLAGS:--L/opt/homebrew/opt/ruby/lib}"
  export CPPFLAGS="${CPPFLAGS:--I/opt/homebrew/opt/ruby/include}"
fi

if [[ ! -S $SSH_AUTH_SOCK && -r ~/.keychain/$HOST-sh ]]; then
  source ~/.keychain/$HOST-sh
fi

# Login shells load .zpath from .zprofile, after path_helper on macOS.
if [[ ! -o login ]]; then
  source "${ZDOTDIR:-$HOME}/.zpath"
fi
