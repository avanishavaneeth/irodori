# 彩り Irodori

An adaptive Hyprland desktop: Quickshell + Waybar + Rofi + Kitty, with every colour generated
from your wallpaper by Matugen (Material You). Calm, rounded, consistent, and Japanese in spirit.

## Design principles
- **Clarity, deference, depth** (Apple HIG): content first, generous spacing, soft layers.
- **Material 3 colour roles** (Google): one wallpaper-derived palette drives GTK, Qt, terminal, bar and lock screen.
- **Japanese 間 (ma)**: restraint and empty space; traditional colour names where possible.

## Install
```bash
git clone https://github.com/<you>/irodori.git ~/irodori
cd ~/irodori
./install.sh --dry-run     # preview; nothing is changed
./install.sh               # symlinks into ~/.config, backing up what exists
```
Before first run: set your own username in `config/qt5ct/qt5ct.conf` and `config/qt6ct/qt6ct.conf`
(`/home/YOUR_USER`), and check `config/hypr/config/monitors.lua` and the wallpaper daemon in `autostart.lua`.

## Packages (Arch)
```bash
./scripts/install-packages.sh --dry-run     # see what would happen
./scripts/install-packages.sh               # installs from packages/*.txt (uses sudo for pacman)
```
Config restore keeps a `.irodori-bak` copy of any file it replaces. Enabling the author's systemd
services is **off** by default; set `IRODORI_ENABLE_SERVICES=1` only after reading `packages/enabled-services.txt`.
NixOS/Fedora paths are untested (`nix/packages.nix` and `package-map.tsv` are not in this repo).

## Documentation
See [docs/quickshell/README.md](docs/quickshell/README.md): install guide, troubleshooting, rollback, audit.

## Requirements
Hyprland, Quickshell, Waybar, Rofi, Kitty, Matugen, fish, playerctl. Optional: starship, lsd, SDDM (Qt6).

## Security
See [SECURITY.md](SECURITY.md). Read scripts before running them.

## Licence
Add a LICENSE file (MIT suggested). `config/quickshell/LICENSE` still has a placeholder copyright holder.
