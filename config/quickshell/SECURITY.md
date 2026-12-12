# Security Policy

## Reporting
Do not open public issues for sensitive vulnerabilities. Use private maintainer contact / GitHub private vulnerability reporting when available.

## Project security notes
- SDDM install/activation is system-level and requires explicit approval.
- Do not run install scripts with sudo without reviewing them.
- Lock screen uses PAM via Quickshell integration; no custom unsafe auth commands.
- Scripts should avoid unsafe shell interpolation and secret leakage.
