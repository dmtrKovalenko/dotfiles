#!/bin/sh
# One query covers all displays in Rift's global workspace mode.
set -eu
rift=/opt/homebrew/opt/rift/bin/rift-cli
bundle=$1
label=$2

find_window() {
    "$rift" query workspaces | /usr/bin/jq -er --arg app "$bundle" '
        [.[] as $ws | $ws.windows[]
         | select(.bundle_id == $app and .externally_managed != true)
         | {rank: [.is_focused, $ws.is_focused, $ws.is_active, (.is_floating | not)],
            index: $ws.index, current: $ws.is_focused, display: $ws.display_uuid, id: .id}]
        | max_by(.rank) // empty
        | select(.display and .id)
        | [.index, .current, .display, (.id | tojson)] | @tsv'
}

if target=$(find_window); then
    read -r index current display window <<EOF
$target
EOF
    # Rift ignores direct focus requests for windows on a hidden workspace.
    if [ "$current" != true ]; then
        "$rift" execute workspace switch "$index" >/dev/null
    fi
    "$rift" execute window focus --window-id "$window" >/dev/null
    # Display focus also centers the pointer on the selected window.
    "$rift" execute display focus --uuid "$display" >/dev/null
else
    # Use normal app launch if Rift is stopped or has no window to focus.
    /usr/bin/open -b "$bundle"
fi
printf '%s\n' "$label"
