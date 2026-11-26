#!/usr/bin/env bash
# niri-compatible screenshot paths for the full-screen/window variants:
#   ~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png
set -euo pipefail

case "${1:-}" in
    area)
        # Plain Print: select an area and copy it straight to the clipboard.
        geometry=$(slurp) || exit 0
        [ -n "$geometry" ] || exit 0
        grim -g "$geometry" - | wl-copy -t image/png
        ;;
    screen|window)
        dir="$HOME/Pictures/Screenshots"
        mkdir -p "$dir"
        file="$dir/Screenshot from $(date +'%Y-%m-%d %H-%M-%S').png"

        if [ "$1" = screen ]; then
            grim "$file"
        else
            geometry=$(swaymsg -t get_tree \
                | jq -r '.. | select(type == "object" and (.type == "con" or .type == "floating_con") and .focused == true) | .rect | "\(.x),\(.y) \(.width)x\(.height)"' \
                | head -n 1)
            [ -n "$geometry" ] || { echo "no focused window found" >&2; exit 1; }
            grim -g "$geometry" "$file"
        fi

        wl-copy -t image/png < "$file"
        ;;
    *)
        echo "usage: $0 area|screen|window" >&2
        exit 2
        ;;
esac
