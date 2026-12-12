# Rollback

## Quickshell config copy
If you used `scripts/install-quickshell-config.sh`, backups are stored under:
- `docs/backups/install-config/<timestamp>/quickshell.bak`

Restore manually by copying that backup back to `${XDG_CONFIG_HOME:-$HOME/.config}/quickshell`.

## Daylight SDDM
Install-script backups:
- `backups/sddm/<timestamp>/`

Uninstall:
```bash
./scripts/uninstall-sddm-theme.sh
```

## External script backups (this machine)
- `docs/backups/scripts-backup/wallpaper-sync.bak`
- `docs/backups/scripts-backup/wallpaper-next.sh.bak`

Restore only with explicit approval (external files outside project dir).
