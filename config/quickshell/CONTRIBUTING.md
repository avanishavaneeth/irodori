# Contributing

## Scope
- Preserve existing functionality/interfaces; avoid unnecessary rewrites.
- Keep changes small, tested, and reversible.

## License of contributions
- Contributions to original project code are intended to be distributed under the project's MIT License (SPDX: `MIT`), see `LICENSE`.
- Contributors must have the right to submit their contributions.
- No copyright assignment requirement.

## Third-party code/assets
- Do not submit code/images/fonts/icons/wallpapers/assets without appropriate redistribution rights.
- Preserve third-party copyright/license notices.
- Track unclear items in `docs/third-party/third-party-licenses.md`.

## Project rules
- Source of truth is this repository/project directory.
- Install/deploy scripts must copy files, never move source files.
- Do not hardcode machine-specific paths/usernames.
- Treat Hyprland/SDDM/Matugen/wallpaper engines/GPU tools as optional where possible.

## Checks
```bash
python3 -m py_compile scripts/*.py
bash -n scripts/*.sh
python3 -m json.tool theme.json >/dev/null
```
