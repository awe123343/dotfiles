# Shared by interactive shells and non-interactive commands (including SSH).
# Keep startup free of external commands. Homebrew provides mosh-server.
typeset -U path PATH
export DEV_DIR="$HOME/Dev"
export DOTNET_ROOT=/usr/local/share/dotnet
export JAVA_HOME=${JAVA_HOME:-/Library/Java/JavaVirtualMachines/zulu-25.jdk/Contents/Home}
export GOPATH="$DEV_DIR/go"
export GOBIN="$GOPATH/bin"
export PNPM_HOME="$HOME/Library/pnpm"

_dev_path=(
  "$DEV_DIR/google-cloud-sdk/bin"
  "$HOME/.local/bin"
  "$HOME/.cargo/bin"
  "$DEV_DIR/flutter/bin"
  "$PNPM_HOME/bin"
  "$GOBIN"
  "$JAVA_HOME/bin"
  "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS"
  /Applications/Ghostty.app/Contents/MacOS
)

if [[ -d /opt/homebrew/opt/ruby/bin ]]; then
  # Derive the gem ABI directory without running Ruby.
  () {
    local gem_home=${GEM_HOME:-/opt/homebrew/lib/ruby/gems/$1}
    _dev_path+=("${gem_home:a}/bin" /opt/homebrew/opt/ruby/bin)
  } /opt/homebrew/opt/ruby/lib/ruby/[0-9]*(N[-1]:t)
  export LDFLAGS="${LDFLAGS:--L/opt/homebrew/opt/ruby/lib}"
  export CPPFLAGS="${CPPFLAGS:--I/opt/homebrew/opt/ruby/include}"
fi

# Respect an inherited fnm selection before falling back to the shim.
[[ -n $FNM_MULTISHELL_PATH && -d $FNM_MULTISHELL_PATH/bin ]] && _dev_path+=("$FNM_MULTISHELL_PATH/bin")
_dev_path+=("$HOME/.local/share/fnm-shim/bin" /opt/homebrew/bin /opt/homebrew/sbin)
path=(
  "${_dev_path[@]}" "${path[@]}"
  "$DOTNET_ROOT" "$HOME/.dotnet/tools" "$DOTNET_ROOT/tools"
  "$HOME/Library/Application Support/Coursier/bin"
)
[[ -o login ]] || unset _dev_path

if [[ ! -S $SSH_AUTH_SOCK && -r ~/.keychain/$HOST-sh ]]; then
  source ~/.keychain/$HOST-sh
fi
