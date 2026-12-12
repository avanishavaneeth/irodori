# Implementation Plan (Phase 4)

## Scope
- Project-local changes only unless separately approved.
- Preserve existing behavior; no wholesale ClockDrawer rewrite.
- No external `~/.config` edits, no sudo/system changes, no Daylight test-mode UI, no push without validation.

## Completed (this pass)
- Phase 3 audit and Phase 4 plan.
- Wallpaper cache compatibility fix in project sync (`wallpaper-current` symlink).
- Hardware export/UI integration in existing SystemWidget + sysinfo backward-compatible GPU fields.
- WallTransition engine fallback hardening.
- Docs consolidated under `docs/`.
- Local installer copy script (`scripts/install-quickshell-config.sh`).

## Next phases
- Phase 5: targeted performance/robustness (ClockDrawer only surgical).
- Phase 9: XDG/portability pass in scripts/QML.
- Phase 10: reduced-motion/scaling/accessibility hooks.
- Phase 12: third-party license/asset audit completion.
- Phase 13: validation matrix and final report.

## Approval gates
- External script edits (`~/.config/hypr/Scripts/wallpaper-next.sh`, `~/.local/bin/wallpaper-sync`).
- Daylight greeter test-mode UI.
- Any sudo/root/SDDM install-activate/service restart/package install.
- GitHub push is approved for validated integration only (no force push/rewrite).
