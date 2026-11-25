#!/usr/bin/env bash
# niri-style preset column widths / window heights for sway.
set -euo pipefail

TREE=$(swaymsg -t get_tree)

focused_dimensions() {
    jq -r '.. | select(type == "object" and (.type == "con" or .type == "floating_con") and .focused == true) | .rect | "\(.width)\t\(.height)"' \
        <<<"$TREE" | head -n 1
}

workspace_dimensions() {
    jq -r '
        def has_focus: any(..; type == "object" and (.type == "con" or .type == "floating_con") and .focused == true);
        .. | select(type == "object" and .type == "workspace" and has_focus) |
        .rect | "\(.width)\t\(.height)"
    ' <<<"$TREE" | head -n 1
}

cycle_preset() {
    local current="$1" preset
    for preset in 33 50 67; do
        if [ "$preset" -gt "$((current + 2))" ]; then
            echo "$preset"
            return
        fi
    done
    echo 33
}

mode=${1:-}
case "$mode" in
    width|height)
        con=$(focused_dimensions)
        ws=$(workspace_dimensions)
        [ -n "$con" ] && [ -n "$ws" ] || exit 1

        if [ "$mode" = "width" ]; then
            con_size=${con%%$'\t'*}
            ws_size=${ws%%$'\t'*}
            axis=width
        else
            con_size=${con#*$'\t'}
            ws_size=${ws#*$'\t'}
            axis=height
        fi

        current=$(awk -v c="$con_size" -v t="$ws_size" \
            'BEGIN { if (t > 0) printf "%.0f", c * 100 / t; else print 0 }')
        preset=$(cycle_preset "$current")
        swaymsg resize set "$axis" "$preset" ppt
        ;;
    maximize)
        swaymsg resize set width 100 ppt
        ;;
    reset)
        swaymsg resize set height 100 ppt
        ;;
    *)
        echo "usage: $0 width|height|maximize|reset" >&2
        exit 2
        ;;
esac
