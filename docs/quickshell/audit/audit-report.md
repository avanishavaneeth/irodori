# Quickshell Project Audit Report (Phase 3)

**Date:** 2026-12-12  
**Project:** `~/.config/quickshell` (source of truth, not a git repo)  
**Scope:** Read-only inspection + targeted safe command checks (no installs, no sudo, no SDDM install/activation/restart, no external config edits)

## Status legend
- **Verified**: confirmed from source/command output.
- **Likely**: evidence-based but not fully runtime-confirmed.
- **Unknown**: needs runtime/environment test or approval.

## Architecture (Verified)
- Entry: `shell.qml`. Theme core: `Theme.qml` + `Colors.qml` + `M3.qml`.
- Main surfaces: `WallpaperPicker.qml`, `LockScreen.qml`, `ClockDrawer.qml` (large), `SystemWidget.qml`, `walltrans/WallTransition.qml`.
- Helpers: Python scripts (`sysinfo.py`, `hardware_probe.py`, etc.) and shell scripts (`wallpaper-sync.sh`, SDDM sync/install/uninstall, export).

## Wallpaper pipeline (Verified)
1. `WallpaperPicker.qml` calls external `~/.config/hypr/Scripts/wallpaper-next.sh`.
2. External script applies wallpaper (xwww/awww/mpvpaper), runs Matugen, reloads apps, writes `~/.cache/wallpaper-current`, then calls `~/.local/bin/wallpaper-sync`.
3. Matugen writes `~/.config/quickshell/theme.wallpaper.json`.
4. `Theme.qml` watches theme files.
5. Project `scripts/wallpaper-sync.sh` writes `~/.cache/wallpaper/path`, `~/.cache/wallpaper/colors.json`, Daylight cache, and now also publishes `~/.cache/wallpaper-current` compatibility symlink (project-local fix).
6. `LockScreen.qml` reads `~/.cache/wallpaper/path`; `ClockDrawer.qml` reads `~/.cache/wallpaper-current`.

## Key findings
- **Cache split (Addressed in project sync):** project sync now publishes both cache path and compat symlink.
- **External script hides sync errors (Verified, external):** `~/.config/hypr/Scripts/wallpaper-next.sh` still suppresses wallpaper-sync errors; not edited (separate approval required).
- **WallTransition engine hardcode (Addressed in project):** `walltrans/WallTransition.qml` now detects `awww`/`swww` or skips final apply.
- **ClockDrawer.qml complexity (Verified):** large file, high regression risk; optimize surgically only.
- **Hardware monitoring (Partially addressed):** `hardware_probe.py` exists; `SystemWidget.qml` now has export action and GPU temp display; no duplicate dashboard.
- **Daylight SDDM (Verified):** source present; SDDM 0.21 + `sddm-greeter-qt6` present locally; not installed/activated; test-mode not run.

## Validation snapshot
- `python3 -m py_compile scripts/*.py` PASS
- `bash -n scripts/*.sh` PASS
- `python3 -m json.tool theme.json theme.wallpaper.json` PASS
- `./scripts/wallpaper-sync.sh --no-sddm` PASS
- `python3 scripts/hardware_probe.py snapshot` PASS
- Export JSON/TXT PASS

## Remaining risks
- No full runtime Quickshell UI test.
- No Daylight greeter test-mode run.
- External wallpaper script still outside project control.
- Cross-distro/compositor/hardware support mostly untested.
