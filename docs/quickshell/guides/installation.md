# Installation / Integration

## 0) Prerequisites (verify first; no auto-install)
Required for full Quickshell shell:
- Quickshell + Qt6/QML modules used by this project
- Python 3 (for helper scripts)

Optional integrations (feature-dependent):
- Hyprland (`hyprctl`) for Hyprland-specific integrations
- Matugen for wallpaper-palette generation
- Wallpaper engines/tools: `xwww` / `awww` / `swww` / `mpvpaper` / `ffmpeg` / ImageMagick (`magick`)
- SDDM + `sddm-greeter-qt6` for Daylight greeter
- `nmcli`, `bluetoothctl`, `playerctl`, `upower`, `lsblk`, `lspci`, `lsusb`, `smartctl`, `nvme`, `nvidia-smi`

## 1) Copy project config (safe, copy-only)
From project root:
```bash
./scripts/install-quickshell-config.sh
```
Default destination: `${XDG_CONFIG_HOME:-$HOME/.config}/quickshell`

Options:
- `--dry-run`
- `--yes`
- `--dest PATH`

The installer copies files only (never moves source) and backs up existing destination under `docs/backups/install-config/<timestamp>/`.

## 2) Manual sync/check (no root)
```bash
./scripts/wallpaper-sync.sh --no-sddm
python3 scripts/hardware_probe.py snapshot
bash scripts/export-system-report.sh json /tmp/quickshell-hw-report.json
```

## 3) Daylight SDDM (optional, approval required for system actions)
Safe test (no install; opens UI, ask before running):
```bash
sddm-greeter-qt6 --test-mode --theme "$PWD/sddm/daylight"
```

Install (copies only, backs up, requires sudo/approval):
```bash
./scripts/install-sddm-theme.sh
```

Sync Daylight cache/assets (no SDDM restart):
```bash
./scripts/sync-sddm-theme.sh
```

## 4) External integration notes (separate approval)
These external files are part of the wallpaper pipeline but were **not modified** by this project pass:
- `~/.config/hypr/Scripts/wallpaper-next.sh`
- `~/.local/bin/wallpaper-sync` (currently wrapper to project script on this system)

Backups exist in `docs/backups/scripts-backup/` for this machine's previous external-script changes.
