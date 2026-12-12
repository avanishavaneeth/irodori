# Hardware Monitoring

## Components
- `scripts/sysinfo.py`: lightweight live metrics for UI (CPU/mem/swap/disk/temp/battery/uptime/load/net/GPU usage/name/VRAM/temp where available).
- `scripts/hardware_probe.py`: broader inventory + live metrics + JSON/CSV/TXT export.
- `scripts/export-system-report.sh`: export wrapper.

## UI integration
- `SystemWidget.qml` shows CPU/memory/disk/temp/battery/uptime and GPU values when available.
- Export action writes report via export script and shows output path/error.
- Missing values are shown as unavailable/N/A (never fake zero).

## Manual checks
```bash
python3 scripts/hardware_probe.py snapshot
bash scripts/export-system-report.sh json /tmp/quickshell-hw-report.json
bash scripts/export-system-report.sh csv /tmp/quickshell-hw-report.csv
bash scripts/export-system-report.sh txt /tmp/quickshell-hw-report.txt
```
