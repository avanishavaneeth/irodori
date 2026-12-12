#!/usr/bin/env bash
# Copy this Quickshell project into the user's config directory.
# SAFE: copies only, never moves/deletes source. Creates backups.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
BACKUP_ROOT="$SRC_DIR/docs/backups/install-config"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/$TS"
YES=0
DRY_RUN=0

usage() {
  cat <<USAGE
Usage: $(basename "$0") [--yes] [--dry-run] [--dest PATH]

Copies the Quickshell project source into a config directory (default: \$XDG_CONFIG_HOME/quickshell).
- Copies only; does NOT move or delete source files.
- Backs up existing destination before overwrite.
- Does not install packages, does not use sudo, does not restart services.

Options:
  --yes        Skip confirmation prompt
  --dry-run    Show actions only
  --dest PATH  Destination directory (default: ${XDG_CONFIG_HOME:-$HOME/.config}/quickshell)
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --yes) YES=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --dest) DEST="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown arg: $1" >&2; usage; exit 2 ;;
  esac
done

log() { printf '[install-quickshell-config] %s\n' "$*"; }
run() { if [[ $DRY_RUN -eq 1 ]]; then printf '[dry-run]'; printf ' %q' "$@"; printf '\n'; else "$@"; fi; }

[[ -d "$SRC_DIR" ]] || { echo "Source dir not found" >&2; exit 1; }
[[ -f "$SRC_DIR/shell.qml" ]] || { echo "shell.qml not found in source; refusing" >&2; exit 1; }

log "Source: $SRC_DIR"
log "Dest:   $DEST"
log "Backup: $BACKUP_DIR"

if [[ $YES -ne 1 ]]; then
  read -r -p "Copy Quickshell config to '$DEST'? [y/N] " ans
  [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]] || { log "Cancelled."; exit 1; }
fi

mkdir -p "$BACKUP_ROOT"
if [[ -e "$DEST" ]]; then
  run mkdir -p "$BACKUP_DIR"
  log "Backing up existing destination..."
  run cp -a "$DEST" "$BACKUP_DIR/quickshell.bak"
fi

run mkdir -p "$(dirname "$DEST")"
run rm -rf "$DEST.tmp"
run mkdir -p "$DEST.tmp"
# Copy project contents except local backup/runtime noise
if command -v rsync >/dev/null 2>&1; then
  run rsync -a --delete \
    --exclude '.git/' \
    --exclude '__pycache__/' \
    --exclude '*.pyc' \
    --exclude '/docs/backups/' \
    "$SRC_DIR/" "$DEST.tmp/"
else
  run cp -a "$SRC_DIR/." "$DEST.tmp/"
  run rm -rf "$DEST.tmp/docs/backups" "$DEST.tmp/.git" "$DEST.tmp/scripts/__pycache__" || true
fi

if [[ $DRY_RUN -eq 0 ]]; then
  rm -rf "$DEST"
  mv "$DEST.tmp" "$DEST"
fi

log "Installed config copy."
log "Next: run/reload Quickshell using your normal session workflow."
log "Rollback: restore '$BACKUP_DIR/quickshell.bak' to '$DEST' if needed."
