#!/usr/bin/env bash
# Irodori installer: symlinks ./config/* into ~/.config.
# Safe by design: no sudo, no downloads, existing files are moved to a timestamped backup.
# Usage: ./install.sh [--dry-run] [app ...]     e.g. ./install.sh --dry-run hypr waybar
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP="$HOME/.config-backup-irodori-$(date +%Y%m%d-%H%M%S)"
DRY=0
apps=()

for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $a" >&2; exit 2 ;;
    *) [[ "$a" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Bad app name: $a" >&2; exit 2; }; apps+=("$a") ;;
  esac
done
if [[ ${#apps[@]} -eq 0 ]]; then
  for d in "$ROOT"/config/*/; do apps+=("$(basename "$d")"); done
fi

run() { if [[ $DRY -eq 1 ]]; then echo "[dry-run] $*"; else "$@"; fi; }

for app in "${apps[@]}"; do
  src="$ROOT/config/$app"
  [[ -d "$src" ]] || { echo "skip: no such app '$app'"; continue; }
  tgt="$DEST/$app"
  if [[ -L "$tgt" && "$(readlink -- "$tgt")" == "$src" ]]; then echo "ok:   $app already linked"; continue; fi
  if [[ -e "$tgt" || -L "$tgt" ]]; then
    run mkdir -p "$BACKUP"
    run mv -- "$tgt" "$BACKUP/$app"
    echo "backup: $tgt -> $BACKUP/$app"
  fi
  run mkdir -p "$DEST"
  run ln -s -- "$src" "$tgt"
  echo "link: $tgt -> $src"
done
echo "Done. Review scripts before first run; personal values (wallpaper path, monitors) may need editing."
