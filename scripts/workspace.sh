#!/usr/bin/env bash
# Sway replacement for niri's dynamic/per-monitor workspace behaviour.
# Workspaces are numbered per output: DP-1 -> 1-9, DP-2 -> 11-19, DP-3 -> 21-29.
set -euo pipefail

WS_JSON=$(swaymsg -t get_workspaces)
OUT_JSON=$(swaymsg -t get_outputs)

focused_field() {
    jq -r --arg field "$1" '.[] | select(.focused == true) | .[$field]' <<<"$WS_JSON" | head -n 1
}

FOCUS_OUT=$(focused_field output)
FOCUS_NAME=$(focused_field name)
FOCUS_NUM=$(focused_field num)

base_for_output() {
    local out="$1" names index
    case "$out" in
        DP-1) echo 0; return ;;
        DP-2) echo 10; return ;;
        DP-3) echo 20; return ;;
    esac

    # Unknown outputs start at 30 so they cannot clash with DP-1..DP-3.
    names=$(jq -r '.[].name' <<<"$OUT_JSON" \
        | grep -v -E '^(DP-1|DP-2|DP-3)$' | sort)
    index=$(printf '%s\n' "$names" | grep -n -x -F "$out" | head -n 1 | cut -d: -f1 || true)
    [ -n "$index" ] || index=1
    echo $(( 20 + index * 10 ))
}

BASE=$(base_for_output "$FOCUS_OUT")

mapfile -t ENTRIES < <(
    jq -r --arg out "$FOCUS_OUT" \
        '.[] | select(.output == $out) | "\(.num)\t\(.name)"' <<<"$WS_JSON" \
        | sort -n -k1,1
)
COUNT=${#ENTRIES[@]}

entry_num() { printf '%s' "${1%%$'\t'*}"; }
entry_name() { printf '%s' "${1#*$'\t'}"; }

CURRENT_INDEX=-1
for i in "${!ENTRIES[@]}"; do
    if [ "$(entry_num "${ENTRIES[$i]}")" = "$FOCUS_NUM" ]; then
        CURRENT_INDEX=$i
        break
    fi
done
[ "$CURRENT_INDEX" -ge 0 ] || CURRENT_INDEX=0

# Compute the target workspace number for stepping within the focused output.
target_for_step() {
    local direction="$1" current=$CURRENT_INDEX count=$COUNT
    local i num min_num=0 max_num=0 next

    if [ "$count" -eq 0 ]; then
        echo "$((BASE + 1))"
        return
    fi

    for i in "${!ENTRIES[@]}"; do
        num=$(entry_num "${ENTRIES[$i]}")
        if [ "$min_num" -eq 0 ] || [ "$num" -lt "$min_num" ]; then
            min_num=$num
        fi
        if [ "$num" -gt "$max_num" ]; then
            max_num=$num
        fi
    done

    if [ "$direction" = "next" ]; then
        if [ "$current" -lt "$((count - 1))" ]; then
            entry_num "${ENTRIES[$((current + 1))]}"
        else
            # niri keeps an empty workspace below the last one. Never reuse an
            # existing number (gaps in numbering are normal in sway).
            next=$((max_num + 1))
            [ "$next" -gt "$((BASE + 9))" ] && next=$((BASE + 1))
            echo "$next"
        fi
    else
        if [ "$current" -gt 0 ]; then
            entry_num "${ENTRIES[$((current - 1))]}"
        elif [ "$min_num" -gt "$((BASE + 1))" ]; then
            # niri's empty-workspace-above-first: insert an empty workspace above.
            echo $((min_num - 1))
        else
            entry_num "${ENTRIES[$((count - 1))]}"
        fi
    fi
}

fuzzy_workspace() {
    local labels=() nums=() choice label found=-1 i

    for i in "${!ENTRIES[@]}"; do
        labels+=("$(entry_name "${ENTRIES[$i]}" | sed -E 's/^[0-9]+://')")
        nums+=("$(entry_num "${ENTRIES[$i]}")")
    done

    choice=$(printf '%s\n' "${labels[@]}" | fuzzel --dmenu --prompt="Workspace: ") || exit 0
    [ -n "$choice" ] || exit 0

    # If the user typed a number-prefixed name, normalise it to the label only.
    label=$(printf '%s' "$choice" | sed -E 's/^[0-9]+://')

    for i in "${!labels[@]}"; do
        if [ "${labels[$i]}" = "$label" ]; then
            found=$i
            break
        fi
    done

    if [ "$found" -ge 0 ]; then
        swaymsg workspace number "${nums[$found]}"
    else
        # Same behaviour as niri's workspace-fuzzel.sh: name the current workspace.
        swaymsg rename workspace to "${FOCUS_NUM}:${label}"
    fi
}

subcommand=${1:-}
arg=${2:-}

case "$subcommand" in
    switch|move)
        if ! [[ "$arg" =~ ^[0-9]$ ]]; then
            echo "usage: $0 switch|move <1-9>" >&2
            exit 2
        fi
        target=$((BASE + arg))
        if [ "$subcommand" = "switch" ]; then
            swaymsg workspace number "$target"
        else
            swaymsg move container to workspace number "$target"
            swaymsg workspace number "$target"
        fi
        ;;
    step|move-step)
        case "$arg" in
            next|prev) ;;
            *) echo "usage: $0 step|move-step <next|prev>" >&2; exit 2 ;;
        esac
        target=$(target_for_step "$arg")
        if [ "$subcommand" = "step" ]; then
            swaymsg workspace number "$target"
        else
            swaymsg move container to workspace number "$target"
            swaymsg workspace number "$target"
        fi
        ;;
    fuzzy)
        fuzzy_workspace
        ;;
    unname)
        swaymsg rename workspace to "$FOCUS_NUM"
        ;;
    *)
        echo "usage: $0 switch|move|step|move-step|fuzzy|unname [arg]" >&2
        exit 2
        ;;
esac
