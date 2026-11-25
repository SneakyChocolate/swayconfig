#!/usr/bin/env bash
# Approximate niri's Mod+J/K: focus/move vertically, then fall through to the
# next/previous workspace when already at the edge of the current workspace.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

focused_id() {
    swaymsg -t get_tree \
        | jq -r '.. | select(type == "object" and (.type == "con" or .type == "floating_con") and .focused == true) | .id' \
        | head -n 1
}

focused_position() {
    swaymsg -t get_tree \
        | jq -r '.. | select(type == "object" and (.type == "con" or .type == "floating_con") and .focused == true) | .rect | "\(.x),\(.y)"' \
        | head -n 1
}

action=${1:-}
direction=${2:-}

case "$action" in
    focus|move) ;;
    *) echo "usage: $0 focus|move <down|up>" >&2; exit 2 ;;
esac
case "$direction" in
    down) step=next ;;
    up) step=prev ;;
    *) echo "usage: $0 focus|move <down|up>" >&2; exit 2 ;;
esac

before_id=$(focused_id)
before_pos=$(focused_position)

if [ "$action" = "focus" ]; then
    swaymsg focus "$direction"
    after_id=$(focused_id)
    if [ "$after_id" = "$before_id" ]; then
        exec "$ROOT/workspace.sh" step "$step"
    fi
else
    swaymsg move "$direction"
    after_pos=$(focused_position)
    if [ "$after_pos" = "$before_pos" ]; then
        exec "$ROOT/workspace.sh" move-step "$step"
    fi
fi
