#!/usr/bin/env bash
# niri-compatible screenshot paths:
#   ~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png
set -euo pipefail

dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/Screenshot from $(date +'%Y-%m-%d %H-%M-%S').png"

case "${1:-}" in
    area)
        grim -g "$(slurp)" "$file"
        ;;
    screen)
        grim "$file"
        ;;
    window)
        geometry=$(swaymsg -t get_tree \
            | jq -r '.. | select(type == "object" and (.type == "con" or .type == "floating_con") and .focused == true) | .rect | "\(.x),\(.y) \(.width)x\(.height)"' \
            | head -n 1)
        [ -n "$geometry" ] || { echo "no focused window found" >&2; exit 1; }
        grim -g "$geometry" "$file"
        ;;
    *)
        echo "usage: $0 area|screen|window" >&2
        exit 2
        ;;
esac
