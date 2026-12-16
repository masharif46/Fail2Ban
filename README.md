# Fail2Ban Baseline Configuration

A small, reviewable baseline for deploying Fail2Ban on systemd-based Linux servers. The repository provides a conservative SSH jail, optional service jail examples, and operator documentation for adapting the configuration to a host's logs and firewall.

Fail2Ban is one layer in a server security program. These files do not replace SSH hardening, application controls, firewall policy, monitoring, or incident response. Review the configuration against your environment before deployment.

## What is included

- **SSH protection:** enabled by default with journal input.
- **Optional service jails:** examples for Postfix, SMTP AUTH, Dovecot IMAP/POP3, Nginx, and Apache HTTP Server. They remain disabled until explicitly enabled.
- **Ban policy:** one-hour initial ban, five failures within ten minutes, and escalating repeat bans capped at one week.
- **Operations guidance:** safe deployment, validation, firewall and proxy considerations, troubleshooting, and unban steps.

## Quick start

The installer detects Debian/Ubuntu or a RHEL-compatible OS, installs Fail2Ban with `apt-get` or `dnf`, deploys the SSH baseline as a configuration drop-in, validates the merged configuration, and starts the service. Review the plan first:

```sh
./scripts/install.sh --dry-run
sudo ./scripts/install.sh
```

The installer does not automatically enable extra repositories on RHEL-family systems. Configure a repository approved for the host if `dnf` cannot find Fail2Ban. It leaves `/etc/fail2ban/jail.local` intact; that file and later local drop-ins can override the baseline.

To enable optional jails during installation, pass only services running on this host. For example:

```sh
sudo ./scripts/install.sh --enable-services postfix-sasl,dovecot,nginx-http-auth
```

The installer uses the OS package's log path and backend defaults. Check that the actual service logs are available before enabling a jail. See [Operations](docs/operations.md) for manual deployment, supported options, and recovery guidance.

## Configuration

| File | Purpose |
|---|---|
| [`jail.local`](jail.local) | Baseline ban policy and enabled SSH jail. |
| [`profiles/services.local.example`](profiles/services.local.example) | Optional, disabled-by-default service jail examples. |
| [`scripts/install.sh`](scripts/install.sh) | OS detection, package installation, configuration deployment, and validation. |
| [`docs/platform-support.md`](docs/platform-support.md) | OS release references, service coverage, and logging notes. |
| [`docs/operations.md`](docs/operations.md) | Deployment, validation, troubleshooting, and operational guidance. |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Expectations for proposed configuration changes. |
| [`SECURITY.md`](SECURITY.md) | Security reporting and deployment cautions. |
| [`CHANGELOG.md`](CHANGELOG.md) | Project change history. |

## Platform scope

The baseline targets current systemd-based Debian/Ubuntu and RHEL-family systems. Release examples and vendor lifecycle links are maintained in [Platform support](docs/platform-support.md). The repository uses each distribution's packaged Fail2Ban filters, log defaults, and firewall actions; it does not claim that every OS image or service configuration has been tested.

## Before production use

- Verify the installed Fail2Ban version supports the configured options.
- Confirm the active firewall manager and Fail2Ban action, including IPv6 behavior.
- Confirm each jail reads the real service logs and recognizes the failure format.
- For proxied services, make sure logs identify the actual client address; otherwise a ban may block a proxy or many legitimate users.
- Keep a recovery session open while changing SSH or firewall settings.
- Review bans and false positives after rollout.

See [Operations](docs/operations.md) for detailed deployment and troubleshooting steps. Contributions should follow [CONTRIBUTING.md](CONTRIBUTING.md).

## Continuous integration

The [GitHub Actions workflow](.github/workflows/ci.yml) checks Bash syntax and ShellCheck, exercises dry-run OS detection on Debian 13, Ubuntu 26.04, and AlmaLinux 10, and runs the installer end to end on Ubuntu 24.04 and 26.04 with an Nginx jail. The RPM path receives OS-detection coverage; package installation is exercised on Ubuntu runners.
