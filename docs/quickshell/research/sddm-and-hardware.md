# Research Notes (SDDM + Hardware)

**Status:** Recreated summary (original detailed notes were lost during a docs reorganization mistake; not a restored backup).

## SDDM / Daylight (verified locally)
- Local system: SDDM `0.21.0-7` (Arch), `sddm-greeter-qt6` present.
- Installed themes observed: `elarun`, `maldives`, `maya` (no Daylight installed).
- Daylight source in this repo: `sddm/daylight/` (`Theme-API 2.0`, `QtVersion=6`, `Main.qml`, `theme.conf`, `ThemePalette.qml`).
- Safe test command (approval required before running UI): `sddm-greeter-qt6 --test-mode --theme "$PWD/sddm/daylight"`.
- Install must be copy-only, backup-aware, no auto-activate, no SDDM restart.

## Hardware monitoring (verified locally)
- `scripts/sysinfo.py`: lightweight UI snapshot (CPU/mem/swap/disk/temp/battery/uptime/net/GPU best-effort).
- `scripts/hardware_probe.py`: broader on-demand inventory/export (JSON/CSV/TXT), uses `/proc`/`/sys` and optional tools (`nvidia-smi`, `smartctl`, `nvme`, `upower`, `lspci`, `lsusb`).
- Missing metrics must be reported as unavailable/null (never fake zero).

## External references (to re-verify before publication)
- SDDM theming docs: https://github.com/sddm/sddm/wiki/Theming
- Qt Quick Controls/QML docs: https://doc.qt.io/
- Linux hwmon/sysfs docs: https://www.kernel.org/doc/html/latest/hwmon/
