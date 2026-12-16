# Fail2Ban service protection

This repository provides a starter Fail2Ban policy for Linux servers. Fail2Ban reads authentication or service logs and asks the host firewall to temporarily block source addresses that match a jail's failure rules.

The configuration is intended for current systemd based Debian/Ubuntu and RHEL-family installations. As of December 2026, current examples include Debian 13.8, Ubuntu 26.10 and 26.04 LTS, and RHEL, Rocky Linux, and AlmaLinux 10.3. Use your OS vendor's latest supported minor release and updates. See the [Debian release page](https://www.debian.org/releases/), [Ubuntu release list](https://ubuntu.com/project/docs/release-team/list-of-releases/), [RHEL release dates](https://access.redhat.com/kb/3078), [Rocky Linux releases](https://docs.rockylinux.org/releases/), and [AlmaLinux release notes](https://wiki.almalinux.org/release-notes/) for current versions. The configuration uses built-in Fail2Ban filters and the log path/backend defaults shipped by the distribution package; actual support depends on the installed Fail2Ban version and service logging setup.

## Services covered

- SSH (`sshd`) is enabled in `jail.local`.
- Postfix SMTP rejection and SMTP AUTH (`postfix`, `postfix-sasl`), Dovecot IMAP/POP3 authentication (`dovecot`), Nginx HTTP authentication and bot search (`nginx-http-auth`, `nginx-botsearch`), and Apache HTTP authentication (`apache-auth`) are present but disabled by default.
- IMAP is commonly provided by Dovecot; enable the `dovecot` jail for its IMAP/POP3 authentication logs. For Cyrus or another IMAP server, use its matching built-in jail and confirm its log source.

Enable only jails for services installed on this host. Filters detect specific events in logs; they do not block all unwanted web traffic or replace application rate limits, firewall policy, or service hardening.

## Install

Install Fail2Ban from a supported repository for your OS release. Package repository availability can differ, especially on RHEL-family systems; use the vendor or distribution community documentation for the correct repository and installation procedure.

### Debian or Ubuntu

```sh
sudo apt update
sudo apt install fail2ban
```

### RHEL family

```sh
sudo dnf install fail2ban
```

If the package is not available, enable only a repository supported for that exact OS release. Ensure the system firewall is active and that Fail2Ban's packaged firewall action matches the firewall manager already used by the host. Do not run competing firewall managers.

## Configure

Review `jail.local`, then copy it as a local override:

```sh
sudo install -m 0644 jail.local /etc/fail2ban/jail.local
```

Back up an existing `/etc/fail2ban/jail.local` before replacing it and retain any local settings you need. The sample leaves optional service jails disabled. Enable one by changing its `enabled` value to `true`; for example, enable `[dovecot]` only when Dovecot is installed and its authentication logs are available to Fail2Ban.

The optional jails use the log paths and backends from the distribution's packaged `/etc/fail2ban/jail.conf`. These defaults commonly point to different files on Debian/Ubuntu and RHEL-family systems. If the jail reports a missing log file or does not detect failures, inspect the effective settings and the service's actual logs before enabling it:

```sh
sudo fail2ban-client -d
sudo journalctl -u fail2ban --since today
```

For file-backed logs, check the paths in the packaged jail configuration and the service's own logging configuration. For journal-backed services, use a filter/backend combination supported by your installed Fail2Ban package. Avoid copying a log path from another OS family without confirming that the file exists.

## Start and verify

Keep an existing remote SSH session open while changing firewall or Fail2Ban settings. Install the configuration, then start and inspect Fail2Ban:

```sh
sudo systemctl enable --now fail2ban
sudo systemctl status fail2ban
sudo fail2ban-client status
sudo fail2ban-client status sshd
```

After enabling an optional jail, verify that it appears in `sudo fail2ban-client status`, then inspect the jail's status and logs. For example:

```sh
sudo fail2ban-client status dovecot
sudo journalctl -u dovecot --since today
sudo journalctl -u postfix --since today
sudo journalctl -u nginx --since today
sudo journalctl -u httpd --since today
sudo journalctl -u apache2 --since today
```

Unit names differ by OS and service. Services may log to files instead of the journal. Confirm the log source before relying on a jail.

## Available jails

Fail2Ban packages ship many more filters. Discover those installed on this host with:

```sh
ls /etc/fail2ban/filter.d
```

Common additional jails include `recidive` for repeat bans and service-specific filters for FTP, mail, DNS, VPN, and web applications. Read the corresponding filter and packaged jail configuration before enabling one. Avoid jails that block normal requests based only on broad bot or request patterns unless you have reviewed their matching behavior.

## Unban an address

Only unban an address after confirming it is safe to do so:

```sh
sudo fail2ban-client set sshd unbanip 203.0.113.25
```

Replace the example address and jail name as needed.

## Operational notes

- Do not add a broad or shared network to `ignoreip` unless you control it; ignored addresses are exempt from bans.
- The sample starts at a one-hour ban and increases repeat bans up to one week. Tune `bantime`, `findtime`, and `maxretry` to suit your environment.
- Confirm the firewall action and active firewall backend on the target OS. Fail2Ban uses the action configured by the installed package unless overridden.
- Use SSH keys and disable password authentication where practical. Fail2Ban complements secure service configuration; it does not replace it.
- Validate new jails with real service logs and review bans for false positives before relying on them in production.
