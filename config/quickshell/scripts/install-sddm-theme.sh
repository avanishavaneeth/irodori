#!/usr/bin/env bash
# Install Daylight SDDM theme from this project into /usr/share/sddm/themes/daylight.
# SAFE: does not delete project source. Backs up existing SDDM config before changing it.
# Requires explicit confirmation unless --yes is passed.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
THEME_SRC="$PROJECT_DIR/sddm/daylight"
THEME_DST="/usr/share/sddm/themes/daylight"
CONF_DIR="/etc/sddm.conf.d"
CONF_FILE="$CONF_DIR/10-daylight.conf"
BACKUP_DIR="$PROJECT_DIR/backups/sddm/$(date +%Y%m%d-%H%M%S)"
YES=0
NO_ACTIVATE=0

for arg in "$@"; do
  case "$arg" in
    --yes) YES=1 ;;
    --no-activate) NO_ACTIVATE=1 ;;
    -h|--help)
      echo "Usage: install-sddm-theme.sh [--yes] [--no-activate]"; exit 0 ;;
    *) echo "Unknown arg: $arg" >&2; exit 2 ;;
  esac
done

log() { printf '[install-daylight] %s\n' "$*"; }
die() { printf '[install-daylight] ERROR: %s\n' "$*" >&2; exit 1; }

[[ -d "$THEME_SRC" ]] || die "Theme source not found: $THEME_SRC"
[[ -f "$THEME_SRC/Main.qml" && -f "$THEME_SRC/metadata.desktop" && -f "$THEME_SRC/theme.conf" ]] || die "Theme source missing required files"

if ! command -v sddm >/dev/null 2>&1; then
  die "sddm is not installed. Install SDDM first (no automatic install performed)."
fi

if command -v sddm-greeter-qt6 >/dev/null 2>&1; then
  log "Found sddm-greeter-qt6 (Qt6 greeter)."
else
  log "WARNING: sddm-greeter-qt6 not found; theme targets Qt6 SDDM greeter."
fi

log "Project source: $THEME_SRC"
log "Install target: $THEME_DST"
log "Config target:  $CONF_FILE"
log "Backup dir:     $BACKUP_DIR"
log "No project files will be deleted."

if [[ $YES -ne 1 ]]; then
  echo
  echo "This will copy Daylight theme to system SDDM directories and optionally set it active."
  echo "It will NOT delete your project files. A backup will be created."
  read -r -p "Continue? [y/N] " ans
  [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]] || die "Cancelled by user"
fi

sudo_cmd=""
if [[ $EUID -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || die "sudo is required to install system theme files"
  sudo_cmd="sudo"
fi

mkdir -p "$BACKUP_DIR"

# Backups
if [[ -d "$THEME_DST" ]]; then
  log "Backing up existing installed Daylight theme..."
  $sudo_cmd cp -a "$THEME_DST" "$BACKUP_DIR/daylight-theme.bak"
fi
if [[ -f "$CONF_FILE" ]]; then
  log "Backing up existing $CONF_FILE..."
  $sudo_cmd cp -a "$CONF_FILE" "$BACKUP_DIR/$(basename "$CONF_FILE").bak"
fi
# Also record current theme setting if present
if [[ -f /etc/sddm.conf ]]; then
  $sudo_cmd cp -a /etc/sddm.conf "$BACKUP_DIR/sddm.conf.bak" || true
fi
if compgen -G "/etc/sddm.conf.d/*.conf" >/dev/null; then
  mkdir -p "$BACKUP_DIR/sddm.conf.d"
  $sudo_cmd cp -a /etc/sddm.conf.d/*.conf "$BACKUP_DIR/sddm.conf.d/" 2>/dev/null || true
fi

# Install theme files (copy, not move)
log "Installing theme files..."
$sudo_cmd mkdir -p "$(dirname "$THEME_DST")"
$sudo_cmd rm -rf "$THEME_DST.tmp"
$sudo_cmd mkdir -p "$THEME_DST.tmp"
$sudo_cmd cp -a "$THEME_SRC/." "$THEME_DST.tmp/"
$sudo_cmd mkdir -p "$THEME_DST.tmp/assets"

# If we have a cached wallpaper, seed it
if [[ -f "$HOME/.cache/daylight-sddm/wallpaper.jpg" ]]; then
  $sudo_cmd cp -f "$HOME/.cache/daylight-sddm/wallpaper.jpg" "$THEME_DST.tmp/assets/wallpaper.jpg" || true
fi
if [[ -f "$HOME/.cache/daylight-sddm/palette.json" ]]; then
  $sudo_cmd cp -f "$HOME/.cache/daylight-sddm/palette.json" "$THEME_DST.tmp/palette.json" || true
  python3 - "$HOME/.cache/daylight-sddm/palette.json" "$THEME_DST.tmp/ThemePalette.qml" <<'PY' || true
import json,sys,os,re
pal=json.load(open(sys.argv[1]))
out=sys.argv[2]
keys=["ink","inkText","glass","muted","pill","pillText","fieldColor","errorColor","accent","bg","fg"]
body='import QtQuick 2.15\n\nQtObject {\n'
for k in keys:
    v=pal.get(k)
    # only plain hex colours may reach the root-owned greeter theme
    if isinstance(v,str) and re.fullmatch(r'#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?', v):
        body+=f'    property color {k}: "{v}"\n'
body+='}\n'
open(out,'w').write(body)
PY
fi

# Permissions: readable by SDDM greeter, not writable by normal users
$sudo_cmd chown -R root:root "$THEME_DST.tmp"
$sudo_cmd find "$THEME_DST.tmp" -type d -exec chmod 755 {} +
$sudo_cmd find "$THEME_DST.tmp" -type f -exec chmod 644 {} +
$sudo_cmd rm -rf "$THEME_DST"
$sudo_cmd mv "$THEME_DST.tmp" "$THEME_DST"

# Activate theme config
if [[ $NO_ACTIVATE -ne 1 ]]; then
  log "Writing SDDM config to activate Daylight..."
  $sudo_cmd mkdir -p "$CONF_DIR"
  tmpconf="$(mktemp)"
  cat > "$tmpconf" <<CONF
[Theme]
Current=daylight
CONF
  $sudo_cmd cp "$tmpconf" "$CONF_FILE"
  rm -f "$tmpconf"
  $sudo_cmd chmod 644 "$CONF_FILE"
else
  log "Skipped activation (--no-activate)."
fi

# Run sync once to publish current wallpaper/palette into installed theme (no restart)
if [[ -x "$PROJECT_DIR/scripts/sync-sddm-theme.sh" ]]; then
  log "Syncing current wallpaper/palette into Daylight..."
  "$PROJECT_DIR/scripts/sync-sddm-theme.sh" || log "WARNING: sync failed (theme is installed; run sync later)"
fi

log "Installed successfully."
log "Backup saved at: $BACKUP_DIR"
log "To test without rebooting display manager: sddm-greeter-qt6 --test-mode --theme $THEME_DST"
log "IMPORTANT: Keep your current session; do not restart SDDM from an active graphical session unless you know how to recover."
