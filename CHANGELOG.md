# Changelog

Notable repository changes are recorded here. This project does not currently publish versioned releases.

## Unreleased

- Restructured the README around configuration scope, deployment, and operational limits.
- Added optional service jail examples for Postfix, SMTP AUTH, Dovecot, Nginx, and Apache HTTP Server.
- Added platform support references, an operations guide, and contributor and security policies.
- Kept SSH as the only jail enabled by the baseline configuration.
- Added a dry-run capable installer that detects Debian/Ubuntu and RHEL-compatible package managers.
- Added GitHub Actions checks for shell lint, OS detection, and Ubuntu installer integration.
- Wait for the Fail2Ban client socket after restarting the service before checking daemon status.
- Restore prior installer-managed drop-ins if validation or service startup fails.
