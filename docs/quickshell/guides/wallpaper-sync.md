# Wallpaper Sync

## Project-owned sync
- Script: `scripts/wallpaper-sync.sh`
- Wrapper: `scripts/sync-sddm-theme.sh`

## What it does
- Detects current wallpaper (or accepts `--wallpaper`).
- Normalizes animated wallpaper to still frame for cache where needed.
- Writes lock cache:
  - `~/.cache/wallpaper/path`
  - `~/.cache/wallpaper/colors.json`
- Writes Daylight cache:
  - `~/.cache/daylight-sddm/wallpaper.jpg`
  - `~/.cache/daylight-sddm/palette.json`
  - `~/.cache/daylight-sddm/sync-meta.json`
- Publishes compatibility symlink:
  - `~/.cache/wallpaper-current` -> normalized/displayable wallpaper image
- Updates installed Daylight theme assets only when target is writable (no SDDM restart).

## Consumers
- `LockScreen.qml` reads `~/.cache/wallpaper/path` + Theme colors.
- `ClockDrawer.qml` reads `~/.cache/wallpaper-current`.
- Daylight SDDM reads `assets/wallpaper.jpg` + `ThemePalette.qml`.

## Manual usage
```bash
./scripts/wallpaper-sync.sh --no-sddm
./scripts/wallpaper-sync.sh --wallpaper /path/to/image.jpg --no-sddm
```

## Known limitations
- External `~/.config/hypr/Scripts/wallpaper-next.sh` is not edited by this pass and may hide sync errors.
- `walltrans/WallTransition.qml` is optional and now detects `awww`/`swww` only.
