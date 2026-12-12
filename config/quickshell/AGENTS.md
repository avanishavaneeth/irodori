# AGENTS.md (for future AI/dev work)

## Project intent
- Quickshell Hyprland desktop shell with Apple/Material 3 visual direction.
- Dynamic colors from wallpaper (Matugen + theme.json/theme.wallpaper.json).
- Daylight SDDM theme must match shell/lock style.

## Do not break
- Keep `Theme.qml` as the color source of truth.
- Preserve existing QML component APIs unless necessary.
- Do not move/delete project source during install; copy only.
- Do not restart SDDM on wallpaper changes.
- Do not install packages or activate SDDM without user approval.

## Known integration points
- Wallpaper picker -> `~/.config/hypr/Scripts/wallpaper-next.sh` -> Matugen -> `theme.wallpaper.json` -> Quickshell reload.
- Lock screen reads `~/.cache/wallpaper/path`.
- Daylight SDDM sync reads Quickshell theme files and writes `~/.cache/daylight-sddm/*`.

## Validation
- `python3 -m py_compile scripts/*.py`
- `bash -n scripts/*.sh scripts/wall-thumbs.sh`
- `python3 -m json.tool *.json`
- `sddm-greeter-qt6 --test-mode --theme $PWD/sddm/daylight` (manual visual check)

## Safe change policy
- Backup external/system files before edits.
- Prefer small, reversible patches.
- Document changes in `docs/`.
