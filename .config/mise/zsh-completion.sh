#!/usr/bin/env bash

set -euo pipefail

dir="$HOME/.local/share/zsh/site-functions"
if [[ $1 == --clean ]]; then
  for file in "$dir"/_*; do
    [[ -L $file && ! -e $file ]] || continue
    if [[ $(readlink "$file") == */mise/installs/*/global/"${file##*/}" ]]; then
      rm -f "$file"
    fi
  done
  exit 0
fi

mkdir -p "$dir"
tmp=$(mktemp "$MISE_TOOL_INSTALL_PATH/.$1.XXXXXX")
trap 'rm -f "$tmp"' EXIT
if (( $# == 2 )); then
  cat "$2" > "$tmp"
elif (( $# == 1 )); then
  "$1" completion zsh > "$tmp"
else
  echo "Usage: $0 COMMAND [COMPLETION_FILE]" >&2
  exit 1
fi
IFS= read -r header < "$tmp"
[[ $header == "#compdef $1" ]]
mv -f "$tmp" "$MISE_TOOL_INSTALL_PATH/_$1"

# Follow the global version even when another version is installed later.
target="${MISE_TOOL_INSTALL_PATH%/*}/global/_$1"
if [[ ! -e $dir/_$1 && ! -L $dir/_$1 ]]; then
  ln -s "$target" "$dir/_$1"
fi
