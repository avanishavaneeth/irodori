#!/usr/bin/env bash
# Starts Waybar and drops the battery module on machines that have no battery (desktops).
# Laptops get your normal config untouched.

CONF="$HOME/.config/waybar/config.jsonc"
STYLE="$HOME/.config/waybar/style.css"

has_battery() {
    local d
    for d in /sys/class/power_supply/*; do
        [ -e "$d/type" ] || continue
        # real internal battery only (ignore wireless mice, controllers, etc.)
        if [ "$(cat "$d/type" 2>/dev/null)" = "Battery" ] \
           && [ "$(cat "$d/scope" 2>/dev/null)" != "Device" ]; then
            return 0
        fi
    done
    return 1
}

killall -q waybar
sleep 0.2

if has_battery; then
    exec waybar -c "$CONF" -s "$STYLE"
else
    TMP="${XDG_RUNTIME_DIR:-/tmp}/waybar-nobattery.jsonc"
    # delete only the "battery", entry in modules-right (not the "battery": { ... } block)
    sed '/^[[:space:]]*"battery",[[:space:]]*$/d' "$CONF" > "$TMP"
    exec waybar -c "$TMP" -s "$STYLE"
fi
