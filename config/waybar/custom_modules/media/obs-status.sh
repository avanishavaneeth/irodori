#!/usr/bin/env bash

# OBS not running: print nothing, so Waybar hides the module
if ! pgrep -x obs > /dev/null; then
    echo '{"text": "", "class": "off"}'
    exit 0
fi

# Running: check whether it's actually recording (needs obs-cmd + OBS WebSocket)
if obs-cmd recording status 2>/dev/null | grep -qiE "active|true|recording"; then
    echo '{"text": "󰑋 REC", "class": "recording", "tooltip": "OBS is recording"}'
else
    echo '{"text": "󰑊 OBS", "class": "running", "tooltip": "OBS is open, not recording"}'
fi
