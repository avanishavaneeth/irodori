#!/usr/bin/env bash

STATE="$HOME/.cache/waybar-window-clock"

active="$(hyprctl activewindow -j 2>/dev/null)"
address="$(jq -r '.address // ""' <<< "$active")"
title="$(jq -r '.title // "Desktop"' <<< "$active")"
now="$(date +%s)"

# If on the desktop, show the clock immediately without tracking/delay
if [[ -z "$address" || "$title" == "Desktop" ]]; then
    jq -cn --arg text " $(date '+%I:%M %p · %A, %d %b')" \
        '{text: $text, tooltip: "Clock"}'
    exit 0
fi

if [[ -f "$STATE" ]]; then
    read -r old_address old_time < "$STATE"

    if [[ "$address" != "$old_address" ]]; then
        old_time="$now"
    fi
else
    old_time="$now"
fi

printf '%s %s\n' "$address" "$old_time" > "$STATE"

if (( now - old_time < 2 )); then
    jq -cn --arg text "$title" \
        '{text: $text, tooltip: "Active window"}'
else
    jq -cn --arg text " $(date '+%I:%M %p · %A, %d %b')" \
        '{text: $text, tooltip: "Clock"}'
fi
