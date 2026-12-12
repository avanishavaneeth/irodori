#!/bin/bash

# Get the current hour in 24-hour format (0-23)
current_hour=$(date +%H)

# Define night hours for a 12-hour block (19:00 to 07:00)
if [ "$current_hour" -ge 19 ] || [ "$current_hour" -lt 7 ]; then
    # It IS within the 12-hour night window: toggle hyprsunset
    if pgrep -x "hyprsunset" > /dev/null; then
        pkill hyprsunset
        notify-send "Hyprsunset" "Night mode off"
    else
        hyprsunset --temperature 5000 &
        notify-send "Hyprsunset" "Night mode on"
    fi
else
    # Outside the window: keep it off
    if pgrep -x "hyprsunset" > /dev/null; then
        pkill hyprsunset
    fi
    notify-send "Hyprsunset" "Night mode off"
fi
