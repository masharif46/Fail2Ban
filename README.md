# Fail2Ban SSH protection

This repository provides a starter Fail2Ban configuration for reducing SSH password-guessing attempts on a Linux server. Fail2Ban watches authentication events and asks the host firewall to block source addresses after repeated failures.

The example targets systemd-based Debian/Ubuntu and RHEL-family systems (such as Rocky Linux, AlmaLinux, and current RHEL). Package names, SSH log sources, and firewall integrations vary by distribution. CentOS 7 is end of life; do not use its installation instructions for a new server.

## What is included

- `jail.local` — an SSH jail with conservative retry limits, a temporary ban, and escalating bans for repeat offenders.

The configuration uses the systemd journal backend and the firewall action supplied by the installed Fail2Ban package. This assumes SSH authentication messages are available in the system journal and that the SSH service is named `sshd` for the jail filter.

## Install

Install Fail2Ban using your distribution's supported package manager. For example:

### Debian or Ubuntu

```sh
sudo apt update
sudo apt install fail2ban
```

### RHEL family

```sh
sudo dnf install fail2ban
```

Some RHEL-family releases provide Fail2Ban through an additional repository. Follow the package guidance for your specific release if `dnf` cannot find it.

Ensure the server's firewall is enabled and managed by the firewall software expected by the installed Fail2Ban package. Avoid enabling a second firewall manager alongside the one already managing the host.

## Configure

Review `jail.local`, then install it as a local override:

```sh
sudo install -m 0644 jail.local /etc/fail2ban/jail.local
```

If `/etc/fail2ban/jail.local` already exists, back it up before replacing it. Check the file for any local settings you need to retain.

The sample does not enable email notifications. If you need notifications, configure an email action and a working mail transport explicitly; placeholder addresses are not usable settings.

## Start and check Fail2Ban

```sh
sudo systemctl enable --now fail2ban
sudo systemctl status fail2ban
sudo fail2ban-client status
sudo fail2ban-client status sshd
```

Check that the jail is active and that the expected SSH events are visible in the system journal:

```sh
sudo journalctl -u sshd --since today
sudo journalctl -u ssh --since today
```

The service may be named `ssh` or `sshd`, and some systems record authentication through a different journal unit. If the jail starts but does not see SSH events, inspect the journal and consult the distribution's Fail2Ban documentation for the correct backend and log source.

## Unban an address

Only unban an address after confirming it is safe to do so:

```sh
sudo fail2ban-client set sshd unbanip 203.0.113.25
```

Replace the example address with the address to unban.

## Operational notes

- Keep an existing SSH session open while changing remote access or firewall settings. Confirm a second login works before closing it.
- Do not add a broad trusted network to `ignoreip` unless you control it; ignored addresses are never banned by this jail.
- Tune `maxretry`, `findtime`, and `bantime` to match your access patterns. Long bans can affect legitimate users behind shared or changing IP addresses.
- Fail2Ban complements SSH hardening; use key-based authentication and disable password authentication where appropriate for your environment.
- Check the installed Fail2Ban version and its packaged action files before changing the firewall action. Firewall backends differ by distribution and release.
