# Compatibility

## Status legend
- **Verified**: tested/confirmed locally.
- **Partially verified**: code path exists / static inspection only.
- **Untested**: not tested.
- **Unsupported**: known incompatible.

## Current matrix
| Area | Status | Notes |
|---|---|---|
| Arch Linux (this machine) | Partially verified | Static checks + some script runs passed. |
| Quickshell/Qt6/QML runtime | Partially verified | Files present; no full runtime session test in this pass. |
| SDDM 0.21 + qt6 greeter present | Verified | Local system check. |
| Daylight test-mode runtime | Untested | Not run (approval required). |
| Hyprland integration | Partially verified | Scripts/config references exist; no full runtime validation. |
| Other Wayland compositors / X11 | Untested | Hyprland-specific pieces may not apply. |
| Wallpaper engines xwww/awww/swww/mpvpaper | Partially verified | Referenced; availability depends on system. |
| Hardware export (local) | Verified | `hardware_probe.py` snapshot/export commands passed. |
