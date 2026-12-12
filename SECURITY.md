# Security

- Read any script before running it. Nothing here needs root except the optional SDDM
  installer (`config/quickshell/scripts/install-sddm-theme.sh`), which asks before using sudo
  and backs up what it replaces.
- `install.sh` never uses sudo and never downloads anything; it only symlinks and backs up.
- Never commit tokens, keys, browser profiles or cookies. `.gitignore` blocks the common ones.
- The lock screen shows the current song (via `playerctl`); remove those widgets in
  `config/hypr/hyprlock.conf` if that is a privacy concern.
- Found a vulnerability? Open a private security advisory on GitHub.
