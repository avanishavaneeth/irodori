#!/usr/bin/env bash
# Checks which of your Arch packages exist on Fedora and NixOS (nixpkgs).
# Run on Arch (needs packages/pkglist-*.txt). Works best if dnf and/or nix are installed.
# Output: package-map.tsv (editable) + AVAILABILITY.md
# Columns: arch_name <TAB> fedora_name <TAB> nix_attr    ("-" = not found)
set -u
cd "$(dirname "$0")/.."
ALLPKGS="$(mktemp)"
cat packages/pkglist-official.txt packages/pkglist-aur.txt 2>/dev/null | sort -u > "$ALLPKGS"
[ -s "$ALLPKGS" ] && echo "Found $(wc -l < "$ALLPKGS") packages" || { echo "No package lists found in packages/."; exit 1; }

# Fedora names
if command -v dnf >/dev/null; then
  dnf repoquery --available --qf '%{name}' 2>/dev/null | sort -u > /tmp/fedora-names.txt
else
  echo "dnf not found -> checking Fedora via web (slower)..."
  : > /tmp/fedora-names.txt
  while read -r p; do
    code=$(curl -s -o /dev/null -w '%{http_code}' "https://packages.fedoraproject.org/pkgs/$p/")
    [ "$code" = 200 ] && echo "$p" >> /tmp/fedora-names.txt
  done < "$ALLPKGS"
fi

# nixpkgs attribute names
if command -v nix-instantiate >/dev/null; then
  nix-instantiate --eval --strict --json -E 'builtins.attrNames (import <nixpkgs> {})' 2>/dev/null \
    | tr ',' '\n' | tr -d '[]"' | sort -u > /tmp/nix-names.txt
else
  echo "nix not found -> checking nixpkgs via search.nixos.org is not scripted; install nix or fill column 3 by hand."
  : > /tmp/nix-names.txt
fi

: > package-map.tsv
miss_f=(); miss_n=()
while read -r p; do
  f="-"; n="-"
  grep -qx "$p" /tmp/fedora-names.txt && f="$p"
  grep -qx "$p" /tmp/nix-names.txt && n="$p"
  # common Arch -> nix naming differences
  [ "$n" = "-" ] && grep -qx "${p%-git}" /tmp/nix-names.txt && n="${p%-git}"
  [ "$n" = "-" ] && grep -qx "${p%-bin}" /tmp/nix-names.txt && n="${p%-bin}"
  [ "$f" = "-" ] && grep -qx "${p%-git}" /tmp/fedora-names.txt && f="${p%-git}"
  [ "$f" = "-" ] && grep -qx "${p%-bin}" /tmp/fedora-names.txt && f="${p%-bin}"
  printf '%s\t%s\t%s\n' "$p" "$f" "$n" >> package-map.tsv
  [ "$f" = "-" ] && miss_f+=("$p")
  [ "$n" = "-" ] && miss_n+=("$p")
done < "$ALLPKGS"

total=$(wc -l < package-map.tsv)
{
  echo "# Package availability"
  echo
  echo "| | Found | Missing |"
  echo "|---|---|---|"
  echo "| Fedora | $((total-${#miss_f[@]})) | ${#miss_f[@]} |"
  echo "| NixOS (nixpkgs) | $((total-${#miss_n[@]})) | ${#miss_n[@]} |"
  echo
  echo "Total checked: $total. Names that differ between distros (e.g. python-* libs, -git/-bin AUR builds) show as missing:"
  echo "edit \`package-map.tsv\` by hand to fix them, then run \`install-any.sh\`."
  echo
  echo "## Missing on Fedora"; for p in "${miss_f[@]}"; do echo "- $p"; done
  echo
  echo "## Missing on NixOS"; for p in "${miss_n[@]}"; do echo "- $p"; done
} > AVAILABILITY.md
echo "Wrote package-map.tsv and AVAILABILITY.md"
