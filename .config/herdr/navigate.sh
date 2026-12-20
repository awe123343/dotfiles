#!/bin/sh
set -eu
bin=${HERDR_BIN_PATH:-herdr}
pane=${HERDR_ACTIVE_PANE_ID:?}
# Defer to nested multiplexers and transports so the remote gets the key.
if ! "$bin" pane process-info --pane "$pane" | jq -e '
  .result.process_info.foreground_processes | length > 0 and
  all(.[]; (.name | split("/")[-1] | test("^(g?[.]?(view|l?n?vim?x?|fzf)(diff)?(-wrapped)?|ssh|mosh(-client)?|tmux|herdr)$";"i") | not))
' >/dev/null; then
  exec "$bin" pane send-keys "$pane" "ctrl+$1"
fi
exec "$bin" pane focus --pane "$pane" --direction "$2"
