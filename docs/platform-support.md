# Platform support

## Supported platform families

The baseline is designed for systemd-based Debian/Ubuntu and RHEL-family systems. It uses the installed Fail2Ban package's built-in filters and firewall actions. It does not pin a Fail2Ban release or hard-code a package repository.

| Platform family | Current release examples (December 2026) | Package manager | Notes |
|---|---|---|---|
| Debian | Debian 13.8 | `apt` | Use the current stable release and security updates. |
| Ubuntu | Ubuntu 26.10; Ubuntu 26.04 LTS | `apt` | Select an interim or LTS release according to your lifecycle requirements. |
| Red Hat Enterprise Linux | RHEL 10.3 | `dnf` | Fail2Ban package availability depends on approved repositories and subscription policy. |
| Rocky Linux | Rocky Linux 10.3 | `dnf` | Use the latest supported minor release. |
| AlmaLinux | AlmaLinux 10.3 | `dnf` | Use the latest supported minor release. |

These are release references, not a claim that this repository has been tested on every image, architecture, kernel, or package build. OS and Fail2Ban versions change; check vendor lifecycle and repository guidance before deployment.

The CI workflow runs the complete installer on Ubuntu 24.04 and 26.04. It checks OS detection in dry-run mode on Debian 13, Ubuntu 26.04, and AlmaLinux 10; it does not install Fail2Ban on an RPM-family runner.

- [Debian releases](https://www.debian.org/releases/)
- [Ubuntu release list](https://ubuntu.com/project/docs/release-team/list-of-releases/)
- [RHEL release dates](https://access.redhat.com/kb/3078)
- [Rocky Linux releases](https://docs.rockylinux.org/releases/)
- [AlmaLinux release notes](https://wiki.almalinux.org/release-notes/)

## Service and logging compatibility

| Service | Built-in jail | Typical purpose | Log source considerations |
|---|---|---|---|
| OpenSSH | `sshd` | SSH authentication failures | Baseline uses the systemd journal. |
| Postfix | `postfix` | Selected SMTP rejections | Use the package-provided backend and log path; avoid banning normal SMTP peers without reviewing match behavior. |
| Postfix SMTP AUTH | `postfix-sasl` | SMTP AUTH failures | Requires Postfix authentication events in the configured log source. |
| Dovecot | `dovecot` | IMAP/POP3 authentication failures | IMAP is usually provided by Dovecot; check whether it logs to journald or a mail log file. |
| Nginx | `nginx-http-auth`, `nginx-botsearch` | HTTP basic auth or known probing patterns | Nginx access/error log paths and custom formats may vary. Bot-search matching can produce false positives. |
| Apache HTTP Server | `apache-auth` | HTTP basic auth failures | Common service names are `apache2` and `httpd`; use the actual error log path. |
| Cyrus IMAP | `cyrus-imap` | IMAP authentication failures | Enable only if the installed Fail2Ban package includes the jail and Cyrus logs are matched. |

Use `fail2ban-client -d` to inspect the effective configuration and `fail2ban-client status <jail>` after enabling a jail. If a jail cannot find its log, fix the configured backend or log path rather than creating an empty log file.
