#!/bin/sh
# Toggle the focused workspace, preserving its window splits and sizes.
set -eu
umask 077
# Use the CLI shipped with the running Homebrew Rift for snapshot compatibility.
PATH="/opt/homebrew/opt/rift/bin:$PATH"
state_dir="${XDG_CACHE_HOME:-$HOME/.cache}/rift/accordion"
mkdir -p "$state_dir"
exec 9>"$state_dir/toggle.lock"
/usr/bin/lockf -t 5 9

active_layout() {
  rift-cli query layout | jq -ce 'select(.is_active_workspace) | {space_id, workspace_id, mode}'
}

layout=$(active_layout)
index=$(printf '%s\n' "$layout" | jq -er '.workspace_id')
space=$(printf '%s\n' "$layout" | jq -er '.space_id')
mode=$(printf '%s\n' "$layout" | jq -er '.mode')
snapshot="$state_dir/$space-$index.ron"

if [ "$mode" != stack ]; then
  pending=$(mktemp "$state_dir/pending.XXXXXXXX")
  trap 'rm -f "$pending"' EXIT
  rift-cli execute save-layout "$pending"
  [ -s "$pending" ] && [ "$(active_layout)" = "$layout" ] || exit 1
  mv -f "$pending" "$snapshot"
  rift-cli execute workspace set-layout stack --workspace-id "$index"
elif [ -s "$snapshot" ]; then
  rift-cli execute load-layout "$snapshot" --scope workspace
  rift-cli query layout --space-id "$space" --workspace-id "$index" |
    jq -e '.mode != null and .mode != "stack"' >/dev/null
  rm -f "$snapshot"
else
  # A stack created before this helper may only have a saved mode.
  previous=$(cat "${TMPDIR:-/tmp}/rift-accordion-prev-$index" 2>/dev/null || true)
  case "$previous" in
    traditional|bsp|master_stack|scrolling|floating) ;;
    *) previous=bsp ;;
  esac
  rift-cli execute workspace set-layout "$previous" --workspace-id "$index"
fi
