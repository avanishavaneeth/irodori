# Troubleshooting

## Wallpaper/colors not syncing
Check:
- `~/.cache/wallpaper/path`
- `~/.cache/wallpaper-current`
- `~/.cache/daylight-sddm/palette.json`
- `~/.cache/daylight-sddm/wallpaper.jpg`

Run:
```bash
./scripts/wallpaper-sync.sh --no-sddm
./scripts/sync-sddm-theme.sh
```

Also confirm Matugen output exists: `~/.config/quickshell/theme.wallpaper.json`.

## Lock screen wallpaper not updating
- `LockScreen.qml` reads `~/.cache/wallpaper/path`.
- On this system, `~/.local/bin/wallpaper-sync` is a wrapper to project script (external; not edited in this pass).

## SDDM test mode fails
- Confirm `sddm-greeter-qt6` is installed.
- Run (only with approval): `sddm-greeter-qt6 --test-mode --theme "$PWD/sddm/daylight"`.

## Hardware report missing values
- Missing values mean unavailable/unsupported/not exposed by tool or permissions.
- Optional tools improve detail: `nvidia-smi`, `upower`, `smartctl`, `nvme`, `lspci`, `lsusb`.
