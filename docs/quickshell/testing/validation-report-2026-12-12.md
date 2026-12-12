# Validation Report (2026-12-12)

## Static checks
| Command | Result |
|---|---|
| `python3 -m py_compile scripts/*.py` | PASS (exit 0) |
| `bash -n scripts/*.sh` | PASS (exit 0) |
| `python3 -m json.tool theme.json` | PASS (exit 0) |
| `python3 -m json.tool theme.wallpaper.json` | PASS (exit 0) |
| `qmllint SystemWidget.qml` | PASS (exit 0, limited Quickshell context) |
| `qmllint walltrans/WallTransition.qml` | PASS (exit 0, limited Quickshell context) |

## Functional checks (safe)
| Check | Result |
|---|---|
| `./scripts/wallpaper-sync.sh --no-sddm` | PASS (exit 0) |
| `~/.cache/wallpaper-current` symlink + `~/.cache/wallpaper/path` | PASS (present/consistent after sync) |
| `python3 scripts/hardware_probe.py snapshot` | PASS (exit 0, null for unavailable metrics) |
| `bash scripts/export-system-report.sh json /tmp/quickshell-hw-report2.json` | PASS (exit 0) |
| `bash scripts/export-system-report.sh txt /tmp/quickshell-hw-report.txt` | PASS (exit 0) |
| `timeout 2 python3 scripts/sysinfo.py | head -1` | PASS (exit 0, backward-compatible fields) |

## Not run (approval/safety)
- Full Quickshell runtime session test.
- Daylight greeter test-mode UI.
- SDDM install/activation (sudo/root).
- External script edits/tests.
- Cross-distro/compositor/hardware matrix.
