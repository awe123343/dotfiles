#!/bin/sh
# The native swap actions are directional. tmux < and > use pane order and wrap.
set -eu
bin=${HERDR_BIN_PATH:-herdr}
pane=${HERDR_ACTIVE_PANE_ID:?}
target=$("$bin" pane layout --pane "$pane" | jq -er --arg id "$pane" --argjson step "$1" '
  [.result.layout.panes[].pane_id] | select(length > 1) |
  index($id) as $i | select($i != null) | .[($i + $step + length) % length]
') || exit 0
[ -n "$target" ] && exec "$bin" pane swap --source-pane "$pane" --target-pane "$target"
