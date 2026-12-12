#!/usr/bin/env bash
# Uninstall Daylight SDDM theme safely. Keeps project source intact.
# Restores previous sddm config backup if available, or removes only Daylight config.

set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
THEME_DST="/usr/share/sddm/themes/daylight"
CONF_FILE="/etc/sddm.conf.d/10-daylight.conf"
BACKUP_ROOT="$PROJECT_DIR/backups/sddm"
YES=0

for arg in "$@"; do
  case "$arg" in
    --yes) YES=1 ;;
    -h|--help) echo "Usage: uninstall-sddm-theme.sh [--yes]"; exit 0 ;;
    *) echo "Unknown arg: $arg" >&2; exit 2 ;;
  esac
done

log() { printf '[uninstall-daylight] %s\n' "$*"; }
die() { printf '[uninstall-daylight] ERROR: %s\n' "$*" >&2; exit 1; }

if [[ $YES -ne 1 ]]; then
  read -r -p "Remove installed Daylight SDDM theme and its config? Project files stay untouched. [y/N] " ans
  [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]] || die "Cancelled"
fi

sudo_cmd=""
if [[ $EUID -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || die "sudo is required"
  sudo_cmd="sudo"
fi

# Remove only the Daylight config we created
if [[ -f "$CONF_FILE" ]]; then
  log "Removing $CONF_FILE"
  $sudo_cmd rm -f "$CONF_FILE"
else
  log "No $CONF_FILE found."
fi

# Restore most recent backup config if it exists and user wants manual choice? keep safe default: don't guess other configs.
latest_backup="$(ls -1dt "$BACKUP_ROOT"/* 2>/dev/null | head -n1 || true)"
if [[ -n "$latest_backup" && -f "$latest_backup/10-daylight.conf.bak" ]]; then
  log "Restoring backed up 10-daylight.conf from $latest_backup"
  $sudo_cmd cp -a "$latest_backup/10-daylight.conf.bak" "$CONF_FILE"
fi

# Remove installed theme dir only
if [[ -d "$THEME_DST" ]]; then
  log "Removing installed theme $THEME_DST"
  $sudo_cmd rm -rf "$THEME_DST"
else
  log "Installed theme not found at $THEME_DST"
fi

log "Done. Project source remains at $PROJECT_DIR/sddm/daylight"
log "If SDDM was using Daylight, set another theme in /etc/sddm.conf or /etc/sddm.conf.d/ before rebooting."
