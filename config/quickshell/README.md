# Quickshell Desktop (Project)

Quickshell-based desktop shell (QML) with helper scripts for theme/wallpaper sync, hardware monitoring, and an optional **Daylight SDDM** theme source.

## Repository layout
- Root QML files (`shell.qml`, `*.qml`): Quickshell application/UI components.
- `scripts/`: executable helpers (wallpaper sync/thumbs, theme, system info, hardware probe/export, SDDM install/sync).
- `sddm/daylight/`: Daylight SDDM theme source (master copy, optional).
- `extras/`: optional runtime/integration config snippets.
- `pam/`: PAM config used by lock screen.
- `docs/`: all documentation (audit, architecture, guides, licensing/legal, troubleshooting, rollback, testing). See `docs/README.md`.

## Key scripts
- `scripts/wallpaper-sync.sh` — sync current wallpaper + colors to lock screen and Daylight SDDM cache/installed theme (no SDDM restart). Also publishes `~/.cache/wallpaper-current` compatibility symlink.
- `scripts/install-quickshell-config.sh` — copy this project into `~/.config/quickshell` (or custom dest) with backup (copy-only).
- `scripts/sync-sddm-theme.sh` — Daylight SDDM sync wrapper.
- `scripts/install-sddm-theme.sh` / `scripts/uninstall-sddm-theme.sh` — optional SDDM theme install/uninstall (approval/sudo required; no auto-activate by default flow).
- `scripts/hardware_probe.py` / `scripts/export-system-report.sh` — hardware inventory/live snapshot/export (JSON/CSV/TXT).
- `scripts/sysinfo.py` — lightweight live stats feed for SystemWidget/ClockDrawer.

## Quick checks (no root)
```bash
python3 -m py_compile scripts/*.py
bash -n scripts/*.sh
python3 scripts/hardware_probe.py snapshot
./scripts/wallpaper-sync.sh --no-sddm
```

## SDDM test (safe, no install; requires approval before running UI)
```bash
sddm-greeter-qt6 --test-mode --theme "$PWD/sddm/daylight"
```

## License
MIT (SPDX: `MIT`). See `LICENSE`.
Copyright holder is currently a placeholder (`[COPYRIGHT HOLDER NAME - TO BE CONFIRMED]`) until confirmed.

See `docs/guides/installation.md`, `docs/guides/install-lock.md`, and `docs/rollback/rollback.md` before installing.
