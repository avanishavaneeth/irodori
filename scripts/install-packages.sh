#!/usr/bin/env bash
# Cross-distro installer: Arch, Fedora, NixOS. Run from your dotfiles repo.
#   Arch   : installs from pkglist-*.txt with a live progress UI
#   Fedora : installs mapped names from package-map.tsv (column 2) via dnf
#   NixOS  : generates nix/packages.nix from package-map.tsv (column 3), then you rebuild
# Also supports optional Quickshell config deployment (copy-only, no sudo/packages).
# Writes INSTALL_REPORT.md at the end. Run check-availability.sh first for Fedora/NixOS.
set -u
cd "$(dirname "$0")"
REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

PROFILE="all"      # all | packages | quickshell
DRY_RUN=0
YES=0
QS_DEST="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
QS_SRC="${REPO_DIR}/config/quickshell"
DO_UNINSTALL=0

usage() {
  cat <<USAGE
Usage: ./install-any.sh [options]

Options:
  --profile <all|packages|quickshell>  Install profile (default: all)
  --quickshell-only                     Shortcut for --profile quickshell
  --packages-only                       Shortcut for --profile packages
  --dry-run                             Show actions without changing system/files
  --yes                                 Skip confirmations (package install still uses sudo)
  --dest <path>                         Quickshell destination (default: \${XDG_CONFIG_HOME:-\$HOME/.config}/quickshell)
  --uninstall-quickshell                Remove only the Quickshell config destination (backup first)
  -h, --help                            Show help

Notes:
  - Quickshell profile copies files only (no sudo, no package install, no service restart).
  - Package install may require sudo and an AUR helper on Arch (existing behavior).
  - Daylight SDDM is NOT installed/activated by this script.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile) PROFILE="${2:-}"; shift 2 ;;
    --quickshell-only) PROFILE="quickshell"; shift ;;
    --packages-only) PROFILE="packages"; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --yes) YES=1; shift ;;
    --dest) QS_DEST="${2:-}"; shift 2 ;;
    --uninstall-quickshell) DO_UNINSTALL=1; PROFILE="quickshell"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
  esac
done

case "$PROFILE" in all|packages|quickshell) ;; *) echo "Invalid profile: $PROFILE" >&2; exit 2 ;; esac

run_cmd() {
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run]'; printf ' %q' "$@"; printf '\n'
  else
    "$@"
  fi
}

confirm() {
  local prompt="$1"
  if [[ $YES -eq 1 ]]; then return 0; fi
  read -r -p "$prompt [y/N] " ans
  [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]]
}

backup_path() {
  local target="$1" ts bdir base
  ts="$(date +%Y%m%d-%H%M%S)"
  bdir="$REPO_DIR/backups/quickshell/$ts"
  mkdir -p "$bdir"
  base="$(basename "$target")"
  cp -a "$target" "$bdir/${base}.bak"
  printf '%s\n' "$bdir/${base}.bak"
}

list_rel_files() {
  # list regular files/links relative to dir; includes hidden files
  local dir="$1"
  (cd "$dir" && find . \( -type f -o -type l \) -print | sed 's|^\./||' | sort)
}

install_quickshell_profile() {
  echo "== Quickshell profile =="
  echo "Source: $QS_SRC"
  echo "Dest:   $QS_DEST"
  if [[ ! -d "$QS_SRC" ]]; then
    echo "ERROR: Quickshell source not found: $QS_SRC" >&2
    return 1
  fi

  if [[ -e "$QS_DEST" && ! -d "$QS_DEST" ]]; then
    echo "ERROR: destination exists but is not a directory: $QS_DEST" >&2
    echo "Refusing to replace a non-directory path automatically." >&2
    return 2
  fi
  if [[ -L "$QS_DEST" ]]; then
    echo "ERROR: destination is a symlink: $QS_DEST" >&2
    echo "Refusing to replace symlinked destination automatically." >&2
    return 2
  fi

  if [[ $DO_UNINSTALL -eq 1 ]]; then
    if [[ ! -e "$QS_DEST" ]]; then
      echo "Nothing to uninstall: $QS_DEST does not exist"
      return 0
    fi
    if ! confirm "Back up and remove '$QS_DEST'?"; then
      echo "Cancelled."; return 1
    fi
    local bak
    if [[ $DRY_RUN -eq 1 ]]; then
      echo "[dry-run] would back up then remove: $QS_DEST"
      echo "Quickshell config would be removed (backup would be kept)."
    else
      bak="$(backup_path "$QS_DEST")"
      echo "Backup: $bak"
      rm -rf -- "$QS_DEST"
      echo "Quickshell config removed (backup kept)."
    fi
    return 0
  fi

  if ! confirm "Copy Quickshell config to '$QS_DEST'?"; then
    echo "Cancelled."; return 1
  fi

  local bak=""
  local -a user_only=()
  local -a modified=()
  if [[ -d "$QS_DEST" ]]; then
    # safety: detect user-only files and local modifications
    while IFS= read -r rel; do
      [[ -z "$rel" ]] && continue
      if [[ ! -e "$QS_SRC/$rel" && ! -L "$QS_SRC/$rel" ]]; then
        user_only+=("$rel")
      else
        # detect type differences (symlink vs regular file) as conflicts too
        if [[ -L "$QS_DEST/$rel" && ! -L "$QS_SRC/$rel" ]] || [[ ! -L "$QS_DEST/$rel" && -L "$QS_SRC/$rel" ]]; then
          modified+=("$rel")
        elif ! cmp -s "$QS_DEST/$rel" "$QS_SRC/$rel"; then
          modified+=("$rel")
        fi
      fi
    done < <(list_rel_files "$QS_DEST")

    if [[ ${#user_only[@]} -gt 0 ]]; then
      echo "Preserving user-only files (not in repo source):"
      printf '  - %s\n' "${user_only[@]}"
    fi
    if [[ ${#modified[@]} -gt 0 ]]; then
      echo "Detected locally modified/conflicting files (destination differs from repo source):"
      printf '  - %s\n' "${modified[@]}"
      if [[ $DRY_RUN -eq 1 ]]; then
        echo "[dry-run] would create backup, then stop (no changes)." >&2
      else
        bak="$(backup_path "$QS_DEST")"
        echo "Backup: $bak" >&2
      fi
      echo "ERROR: refusing to silently overwrite modified files." >&2
      echo "Resolve manually: review/merge changes, then rerun after moving customized files or restoring intended state." >&2
      echo "No files were changed." >&2
      return 2
    fi

    if [[ $DRY_RUN -eq 1 ]]; then
      echo "[dry-run] would back up existing destination: $QS_DEST"
    else
      bak="$(backup_path "$QS_DEST")"
      echo "Backup: $bak"
    fi
  fi

  run_cmd mkdir -p "$(dirname "$QS_DEST")"
  run_cmd rm -rf "$QS_DEST.tmp"
  run_cmd mkdir -p "$QS_DEST.tmp"

  if command -v rsync >/dev/null 2>&1; then
    if ! run_cmd rsync -a --delete \
      --exclude '.git/' \
      --exclude '__pycache__/' \
      --exclude '*.pyc' \
      --exclude 'docs/' \
      "$QS_SRC/" "$QS_DEST.tmp/"; then
      [[ $DRY_RUN -eq 0 ]] && rm -rf "$QS_DEST.tmp"
      echo "ERROR: failed to copy Quickshell files." >&2
      return 1
    fi
  else
    if ! run_cmd cp -a "$QS_SRC/." "$QS_DEST.tmp/"; then
      [[ $DRY_RUN -eq 0 ]] && rm -rf "$QS_DEST.tmp"
      echo "ERROR: failed to copy Quickshell files." >&2
      return 1
    fi
  fi

  # preserve user-only files
  if [[ ${#user_only[@]} -gt 0 ]]; then
    for rel in "${user_only[@]}"; do
      if [[ $DRY_RUN -eq 1 ]]; then
        printf '[dry-run] preserve user-only %q\n' "$rel"
      else
        mkdir -p "$QS_DEST.tmp/$(dirname "$rel")"
        if ! cp -a "$QS_DEST/$rel" "$QS_DEST.tmp/$rel"; then
          rm -rf "$QS_DEST.tmp"
          echo "ERROR: failed to preserve user-only file: $rel" >&2
          return 1
        fi
      fi
    done
  fi

  if [[ $DRY_RUN -eq 0 ]]; then
    local old_tmp="$QS_DEST.old.$$"
    if [[ -e "$QS_DEST" ]]; then
      if ! mv "$QS_DEST" "$old_tmp"; then
        rm -rf "$QS_DEST.tmp"
        echo "ERROR: failed to move existing destination aside." >&2
        return 1
      fi
    fi
    if mv "$QS_DEST.tmp" "$QS_DEST"; then
      rm -rf "$old_tmp"
    else
      # recovery
      if [[ -e "$old_tmp" && ! -e "$QS_DEST" ]]; then
        mv "$old_tmp" "$QS_DEST" || true
      fi
      rm -rf "$QS_DEST.tmp"
      echo "ERROR: failed to place new config; attempted recovery." >&2
      return 1
    fi
  else
    run_cmd rm -rf "$QS_DEST.tmp"
  fi

  echo "Quickshell config deployed."
  echo "Optional next steps (manual): review docs/quickshell/guides/installation.md"
  echo "No packages/services/SDDM were changed by this profile."
}

if [[ "$PROFILE" == "quickshell" ]]; then
  install_quickshell_profile
  exit $?
fi

if [[ "$PROFILE" == "packages" ]]; then
  echo "Profile: packages (no config copy, no Quickshell deployment)."
fi

# --- Existing package/config install flow (default/all/packages) ---
. /etc/os-release
DISTRO="${ID:-unknown}"
case " ${ID_LIKE:-} $ID " in *" arch "*) DISTRO=arch;; esac
LOG=install.log; REPORT=INSTALL_REPORT.md; : > "$LOG"

R=$'\e[0m'; B=$'\e[1m'; DIM=$'\e[2m'
C1=$'\e[38;5;141m'; C2=$'\e[38;5;117m'; OK=$'\e[38;5;114m'; BAD=$'\e[38;5;203m'; WARN=$'\e[38;5;221m'
SPIN=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
trap 'tput cnorm 2>/dev/null; echo' EXIT; tput civis 2>/dev/null

queue=(); missing=()
case "$DISTRO" in
  arch|endeavouros|manjaro|cachyos)
    DISTRO=arch
    for f in packages/pkglist-official.txt packages/pkglist-aur.txt; do
      [ -f "$f" ] || continue
      while read -r p; do [ -n "$p" ] && queue+=("$([ "$f" = packages/pkglist-aur.txt ] && echo aur || echo pac):$p"); done < "$f"
    done ;;
  fedora)
    [ -f package-map.tsv ] || { echo "Run check-availability.sh on Arch first."; exit 1; }
    while IFS=$'\t' read -r a f n; do
      if [ "$f" = "-" ]; then missing+=("$a"); else queue+=("dnf:$f"); fi
    done < package-map.tsv ;;
  nixos)
    [ -f package-map.tsv ] || { echo "Run check-availability.sh on Arch first."; exit 1; }
    mkdir -p nix
    { echo "{ pkgs, ... }: {"; echo "  environment.systemPackages = with pkgs; ["
      while IFS=$'\t' read -r a f n; do
        if [ "$n" = "-" ]; then missing+=("$a"); else echo "    $n"; fi
      done < package-map.tsv
      echo "  ];"; echo "}"; } > nix/packages.nix
    ;;
  *) echo "Unsupported distro: $DISTRO"; exit 1 ;;
esac

total=${#queue[@]}; installed=0; skipped=0; failed=0; failed_list=(); done_n=0
start=$(date +%s)

bar() { local fill=$(( $1 * $2 / 100 )) i out=""; for ((i=0;i<$2;i++)); do ((i<fill)) && out+="${C1}█" || out+="${DIM}░"; done; printf "%s%s" "$out" "$R"; }
draw() {
  local pct=$(( total ? done_n * 100 / total : 100 )) el=$(( $(date +%s) - start ))
  printf '\e[H\e[2J\n  %s%s  %s SETUP%s\n\n' "$B" "$C1" "${DISTRO^^}" "$R"
  printf "  %s  %s%3d%%%s\n\n  %s%s%s %s%s%s\n\n" "$(bar $pct 40)" "$B" "$pct" "$R" "$C2" "${SPIN[$2]}" "$R" "$B" "$1" "$R"
  printf "  %s✔ installed%s %-5d  %s• skipped%s %-5d  %s✘ failed%s %-5d\n" "$OK" "$R" "$installed" "$WARN" "$R" "$skipped" "$BAD" "$R" "$failed"
  printf "  %s%d / %d packages   %02d:%02d elapsed%s\n" "$DIM" "$done_n" "$total" $((el/60)) $((el%60)) "$R"
}
is_installed() {
  case "$1" in
    pac|aur) pacman -Qi "$2" >/dev/null 2>&1 ;;
    dnf) rpm -q "$2" >/dev/null 2>&1 ;;
  esac
}
install_cmd() {
  case "$1" in
    pac) sudo pacman -S --needed --noconfirm "$2" ;;
    aur) if command -v yay >/dev/null; then yay -S --needed --noconfirm "$2"; elif command -v paru >/dev/null; then paru -S --needed --noconfirm "$2"; else return 1; fi ;;
    dnf) sudo dnf install -y "$2" ;;
  esac
}

if [ "$DISTRO" != nixos ]; then
  sudo -v || exit 1
  for entry in "${queue[@]}"; do
    kind=${entry%%:*}; pkg=${entry#*:}
    if is_installed "$kind" "$pkg"; then skipped=$((skipped+1)); done_n=$((done_n+1)); continue; fi
    install_cmd "$kind" "$pkg" >>"$LOG" 2>&1 & pid=$!; f=0
    while kill -0 $pid 2>/dev/null; do draw "$pkg" $((f%10)); f=$((f+1)); sleep 0.1; done
    if wait $pid; then installed=$((installed+1)); else failed=$((failed+1)); failed_list+=("$pkg"); fi
    done_n=$((done_n+1))
  done
  # restore configs (original behavior for all; skipped for packages-only profile)
  if [[ "$PROFILE" == "all" ]]; then
    if [ -d config ]; then rsync -a --backup --suffix=".irodori-bak" config/ "${XDG_CONFIG_HOME:-$HOME/.config}/" >>"$LOG" 2>&1 && configs=restored || configs=failed; else configs="no config/ folder"; fi
    # services only make sense on same-family systems
    if [ "$DISTRO" = arch ] && [ -f packages/enabled-services.txt ] && [ "${IRODORI_ENABLE_SERVICES:-0}" = 1 ]; then
      while read -r s; do sudo systemctl enable "$s" >>"$LOG" 2>&1; done < packages/enabled-services.txt
    fi
  else
    configs="skipped (packages-only profile)"
  fi
else
  total=$(grep -c '^    ' nix/packages.nix); installed=$total; done_n=$total
  if [[ "$PROFILE" == "all" ]]; then
    if [ -d config ]; then rsync -a --backup --suffix=".irodori-bak" config/ "${XDG_CONFIG_HOME:-$HOME/.config}/" >>"$LOG" 2>&1 && configs=restored || configs=failed; else configs="no config/ folder"; fi
  else
    configs="skipped (packages-only profile)"
  fi
fi

# NOTE: profile=all keeps original behavior (restores files/ to $HOME above).
# Use --profile quickshell for safe copy-only Quickshell deployment with conflict checks.

el=$(( $(date +%s) - start ))
printf '\e[H\e[2J\n  %s%sAll done!%s\n\n  %s\n\n  ✔ %d installed  • %d skipped  ✘ %d failed  ? %d unavailable\n  Report: %s\n' \
  "$B" "$OK" "$R" "$(bar 100 40)" "$installed" "$skipped" "$failed" "${#missing[@]}" "$REPORT"
[ "$DISTRO" = nixos ] && printf '\n  Next: add ./nix/packages.nix to imports in /etc/nixos/configuration.nix, then:\n  sudo nixos-rebuild switch\n'

{
  echo "# Install Report ($DISTRO)"; echo; echo "_$(date '+%Y-%m-%d %H:%M')_"; echo
  echo "| | Count |"; echo "|---|---|"
  echo "| Total in queue | $total |"; echo "| Installed / written | $installed |"
  echo "| Already installed | $skipped |"; echo "| Failed | $failed |"
  echo "| Not available on $DISTRO | ${#missing[@]} |"; echo "| Configs | $configs |"
  echo "| Time | $((el/60))m $((el%60))s |"; echo
  [ "$failed" -gt 0 ] && { echo "## Failed"; for p in "${failed_list[@]}"; do echo "- $p"; done; echo; }
  [ "${#missing[@]}" -gt 0 ] && { echo "## Not available (try Flatpak, COPR, or edit package-map.tsv)"; for p in "${missing[@]}"; do echo "- $p"; done; }
} > "$REPORT"
