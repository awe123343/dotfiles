#!/bin/sh
# Herdr hides the entire right side if it competes with the tabs. Drop detail first.
bin=${HERDR_BIN_PATH:-herdr}
pane=${HERDR_ACTIVE_PANE_ID:-}
[ -n "$pane" ] || exit 0
cwd=${HERDR_ACTIVE_PANE_CWD:-$PWD}
dir=${cwd##*/}
width=$("$bin" pane layout --pane "$pane" | jq -r '.result.layout.area.width // 0')
[ "${width:-0}" -ge 70 ] || exit 0
app=$("$bin" pane process-info --pane "$pane" |
  jq -r '.result.process_info.foreground_processes[0].name // empty | split("/")[-1] | .[:12]')
label=$("$bin" workspace list | jq -r --arg id "$HERDR_ACTIVE_WORKSPACE_ID" '
  .result.workspaces[] | select(.workspace_id==$id) | .label[:15]')
dir=$(printf '%s' "${dir:-/}" | cut -c 1-15)
if [ "$width" -ge 110 ]; then
  metrics=$(sh "$HOME/.config/herdr/metrics.sh")
  cpu=${metrics%|*}
  battery=${metrics#*|}
elif [ "$width" -lt 90 ]; then
  label=
fi
printf ' %s%s%s%s%s\n' "$dir" "${app:+   $app}" "${cpu:+   $cpu%}" "${label:+   $label}" "${battery:+  󰁹 $battery%}"
