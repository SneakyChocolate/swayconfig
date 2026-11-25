#!/usr/bin/env bash
# Approximate niri's Home/End: focus or move a container to the first/last
# sibling by walking left/right until nothing changes.
set -euo pipefail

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
edge=${2:-}

case "$action" in
    focus|move) ;;
    *) echo "usage: $0 focus|move <first|last>" >&2; exit 2 ;;
esac
case "$edge" in
    first) direction=left ;;
    last) direction=right ;;
    *) echo "usage: $0 focus|move <first|last>" >&2; exit 2 ;;
esac

before_id=$(focused_id)
before_pos=$(focused_position)

for ((i = 0; i < 30; i++)); do
    if [ "$action" = "focus" ]; then
        swaymsg focus "$direction"
        after=$(focused_id)
        [ "$after" = "$before_id" ] && break
        before_id=$after
    else
        swaymsg move "$direction"
        after=$(focused_position)
        [ "$after" = "$before_pos" ] && break
        before_pos=$after
    fi
done
