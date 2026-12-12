# Architecture

## Entry points
- `shell.qml`: main Quickshell entry point.
- `Theme.qml`: singleton theme/palette source of truth.
- `Colors.qml` / `M3.qml` / `Motion.qml` / `Appearance.qml` / `Config.qml` / `ShellState.qml` / `I18n.qml`: shared singletons.

## Main UI components
- `WallpaperPicker.qml`: wallpaper selection UI.
- `LockScreen.qml`: Quickshell lock screen (PAM) using Theme + cached wallpaper path.
- `ClockDrawer.qml`: main drawer (calendar/music/system/profile/workspaces/etc.).
- `SystemWidget.qml`: desktop system stats widget + export action.
- `walltrans/WallTransition.qml`: optional transition surface; detects `awww`/`swww` setter with fallback.

## Theme/wallpaper pipeline
- External: `~/.config/hypr/Scripts/wallpaper-next.sh` applies wallpaper, runs Matugen, reloads apps.
- Matugen config: `~/.config/matugen/config.toml` writes `~/.config/quickshell/theme.wallpaper.json`.
- Project sync: `scripts/wallpaper-sync.sh` writes lock/Daylight caches and publishes `~/.cache/wallpaper-current` compatibility symlink.

## Cache paths
- `~/.config/quickshell/theme.wallpaper.json`
- `~/.cache/wallpaper/path`
- `~/.cache/wallpaper/colors.json`
- `~/.cache/wallpaper-current`
- `~/.cache/daylight-sddm/`

## Hardware monitoring
- `scripts/sysinfo.py`: lightweight live snapshot for UI.
- `scripts/hardware_probe.py`: broader on-demand inventory/export (JSON/CSV/TXT).
- `scripts/export-system-report.sh`: export wrapper.

## SDDM Daylight
- Source: `sddm/daylight/`.
- Sync/install/uninstall scripts in `scripts/` (copy-only install, backup-aware, no auto-restart).
