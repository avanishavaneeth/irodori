#!/bin/bash

CONFIG="$HOME/.config/waybar/config.jsonc"

# Detect current position
if grep -q '"position": "top"' "$CONFIG"; then
    sed -i 's/"position": "top"/"position": "bottom"/' "$CONFIG"
    # Optional: swap the vertical margins so the gap stays consistent
    sed -i 's/"margin-top": 6/"margin-top": 0/' "$CONFIG"
    sed -i 's/"margin-bottom": 6/"margin-bottom": 6/' "$CONFIG"
else
    sed -i 's/"position": "bottom"/"position": "top"/' "$CONFIG"
    sed -i 's/"margin-top": 0/"margin-top": 6/' "$CONFIG"
    sed -i 's/"margin-bottom": 6/"margin-bottom": 6/' "$CONFIG"
fi

# Reload Waybar (keeps state, just moves the bar)
pkill -SIGUSR2 waybar
