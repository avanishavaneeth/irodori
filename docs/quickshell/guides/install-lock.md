# Lock Screen / Hypridle Notes

## Quickshell lock
- Lock screen is implemented in `LockScreen.qml` (Quickshell WlSessionLock + PAM).
- Manual test: `qs ipc call lock lock` (test safely; keep a TTY session available).
- PAM config used by project: `pam/password.conf`.

## Hypridle example
- Example config: `extras/hypridle.conf`.
- Typical lock command pattern:
  - `qs ipc call lock lock || pidof hyprlock || hyprlock`
- This keeps Hyprlock as fallback.

## Safety
- Do not replace PAM auth with custom shell/password commands.
- Keep Hyprlock available as fallback during lock-screen changes.
- Do not restart services automatically.
