#!/usr/bin/env bash
# Exact niri port: wl-mirror the currently focused output.
set -euo pipefail

output=$(swaymsg -t get_outputs \
    | jq -r '.[] | select(.focused == true) | .name' | head -n 1)

if [ -z "$output" ]; then
    output=$(swaymsg -t get_workspaces \
        | jq -r '.[] | select(.focused == true) | .output' | head -n 1)
fi

[ -n "$output" ] || { echo "no focused output found" >&2; exit 1; }
exec wl-mirror "$output"
