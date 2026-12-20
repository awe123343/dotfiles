#!/bin/sh
# Build the personal layouts from the currently installed Herdr App.
set -eu
umask 077
src=$(CDPATH= cd "$(dirname "$0")" && pwd)
app=$src/../herdr-app
tui=$HOME/.config/herdr
gui=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
mode=${1:-all}
case $mode in all|tui|app) ;; *) echo "Usage: $0 [all|tui|app]" >&2; exit 2;; esac
command -v jq >/dev/null || { echo "Install jq first" >&2; exit 1; }

stage=$(mktemp -d "${TMPDIR:-/tmp}/everblush.XXXXXX")
trap 'rm -rf "$stage"' EXIT
backup=
put() {
  if cmp -s "$1" "$2"; then return; fi
  mkdir -p "$(dirname "$2")"
  if [ -f "$2" ]; then
    if [ -z "$backup" ]; then
      backup=$(mktemp -d "$HOME/.config/everblush-backup.XXXXXX")
      echo "Backup: $backup"
    fi
    mkdir -p "$backup/$3"
    cp -p "$2" "$backup/$3/"
  fi
  cp "$1" "$2.tmp.$$"
  mv "$2.tmp.$$" "$2"
}

if [ "$mode" != tui ]; then
  current=$(herdr-app status | jq -er '.layout') || { echo "Open Herdr App first" >&2; exit 1; }
  case "$current" in
    terminals|everblush-terminal) active=everblush-terminal ;;
    *) active=everblush ;;
  esac
  # check writes type definitions alongside the mod. Keep those out of dotfiles.
  mkdir "$stage/everbar"
  cp "$app/mods/everbar/main.js" "$app/mods/everbar/mod.json" "$stage/everbar/"
  herdr-app check "$stage/everbar"
  version=$(herdr-app --version | awk '{print $NF}')
  for base in main terminals; do
    jq -e --arg version "$version" --arg base "$base" -f "$app/layout.jq" "$gui/layouts/$base.json" > "$stage/$base.json"
  done
  jq -f "$app/keys.jq" "$gui/keys.json" > "$stage/keys.json"
  ghostty_config=$src/../ghostty/config
  if command -v ghostty >/dev/null; then
    ghostty +show-config --changes-only=false > "$stage/ghostty"
    ghostty_config=$stage/ghostty
  fi
  jq -Re -s -f "$app/typography.jq" "$ghostty_config" > "$stage/typography.json"
fi

if command -v nvim >/dev/null; then
  put "$src/herdr-navigation.lua" "${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/plugin/herdr-navigation.lua" nvim
fi
put "$src/metrics.sh" "$tui/metrics.sh" herdr

if [ "$mode" != tui ]; then
  put "$app/themes/everblush.json" "$gui/themes/everblush.json" themes
  for file in mod.json main.js; do
    put "$stage/everbar/$file" "$gui/mods/everbar/$file" everbar
  done
  for name in everblush everblush-terminal; do
    case "$name" in everblush) base=main ;; everblush-terminal) base=terminals ;; esac
    if [ ! -f "$gui/layouts/$name.json" ]; then
      herdr-app do layout.clone --name "$base" --as "$name"
    fi
    put "$app/layouts/$name.svg" "$gui/layouts/$name.svg" layouts
    put "$stage/$base.json" "$gui/layouts/$name.json" layouts
  done
  # Cloning may copy saved options into settings.json. Merge only after both clones exist.
  if [ -s "$gui/settings.json" ]; then
    jq -e --slurpfile type "$stage/typography.json" '. + $type[0]' "$gui/settings.json" > "$stage/settings.json"
  else
    cp "$stage/typography.json" "$stage/settings.json"
  fi
  put "$stage/settings.json" "$gui/settings.json" herdr-app
  put "$stage/keys.json" "$gui/keys.json" herdr-app
  herdr-app do layout.switch --name "$active"
  sleep 1
  herdr-app status | jq -e --arg active "$active" --slurpfile type "$stage/typography.json" '
    if .layout==$active and .errors==[] and .zoom==1 and .font_size==$type[0].font_size
    then {layout, zoom, font_size} else error(tostring) end'

  # GPUI reads this once at startup. Keep any explicit per-app preference.
  if [ "$(uname -s)" = Darwin ] && ! defaults read dev.herdr.app AppleFontSmoothing >/dev/null 2>&1; then
    defaults write dev.herdr.app AppleFontSmoothing -int 0
    echo "Quit and reopen Herdr App to apply the font smoothing change."
  fi
fi

if [ "$mode" != app ]; then
  for file in status.sh navigate.sh swap.sh config.toml; do
    put "$src/$file" "$tui/$file" herdr
  done
  if [ -S "$tui/herdr.sock" ] && herdr status server | grep -q 'status: running'; then
    herdr server reload-config | jq -e 'if .result.diagnostics==[] then .result.status else error(tostring) end'
  fi
fi
