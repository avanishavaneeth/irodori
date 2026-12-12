-------------------
---- AUTOSTART ----
-------------------
hl.on("hyprland.start", function()
  hl.exec_cmd("~/.local/bin/xwww-daemon")
  hl.exec_cmd("sleep 1 && ~/.local/bin/xwww restore")
  hl.exec_cmd("bash ~/.config/hypr/Scripts/restart-swayosd.sh")
  hl.exec_cmd("hyprsunset")
  hl.exec_cmd("systemctl --user start hyprpolkitagaent")
  hl.exec_cmd("~/.config/waybar/launch.sh")
  hl.exec_cmd("qs -c ~/.config/quickshell")
end)
