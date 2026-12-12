
#!/usr/bin/env bash

workspace=$(hyprctl activeworkspace -j)

layout=$(jq -r '.tiledLayout // "unknown"' <<< "$workspace")

case "$layout" in
    dwindle)
        icon="󰙀"
        ;;
    master)
        icon="󰕰"
        ;;
    scrolling)
        icon="󰖯"
        ;;
    monocle)
        icon="󰊓"
        ;;
    *)
        icon="󰘔"
        ;;
esac

printf '{"text":"%s %s","tooltip":"Current layout: %s"}\n' \
    "$icon" "$layout" "$layout"

