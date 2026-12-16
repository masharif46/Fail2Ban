# Operations

## Deployment checklist

1. Confirm the host's OS release, Fail2Ban version, firewall manager, and service log sources.
2. Keep a working administrative session open, especially when changing SSH or firewall policy.
3. Preserve existing files under `/etc/fail2ban/`; the installer backs up only its own managed drop-ins.
4. Install the baseline drop-in. Enable optional jails only after confirming they exist and their logs are available.
5. Validate the configuration, restart or reload Fail2Ban, and confirm expected jails are active.
6. Review logs and bans after rollout for missed events and false positives.

## Install the baseline

From the repository root, the automatic installer is the recommended path:

```sh
./scripts/install.sh --dry-run
sudo ./scripts/install.sh
```

It detects Debian/Ubuntu and RHEL-compatible OS families, installs the package, backs up any prior installer-managed file, deploys the baseline, validates the merged configuration, and starts Fail2Ban. It leaves a pre-existing `/etc/fail2ban/jail.local` untouched. Because Fail2Ban loads this baseline as a `.conf` drop-in before `jail.local` and `.local` drop-ins, site-specific settings can override it.

If configuration validation or service startup fails, the installer restores its previous managed drop-ins. The Fail2Ban package remains installed; inspect the reported error and service journal before retrying.

To enable optional jails, select only services installed on the host:

```sh
sudo ./scripts/install.sh --enable-services postfix-sasl,dovecot
```

The available jail names are listed by `./scripts/install.sh --help`. The script writes only the selected jails to its managed `.local` drop-in; it backs up an existing file at that path. Do not enable every example on every host. For manual deployment, install `jail.local` as `/etc/fail2ban/jail.d/10-fail2ban-baseline.conf`, preserving existing files and reviewing the effective configuration.

## Validate and activate

```sh
sudo fail2ban-client --test
sudo systemctl restart fail2ban
sudo fail2ban-client status
sudo fail2ban-client status sshd
```

For each optional jail, query its status by name. Check the Fail2Ban service log for configuration or log-reader errors:

```sh
sudo journalctl -u fail2ban --since today
```

A successful configuration check confirms that Fail2Ban can parse the configuration. It does not prove that the filter matches the host's real log format or that the firewall action works as intended.

## Firewall and network considerations

- Confirm the action selected by the installed package works with the host's active firewall manager and IPv4/IPv6 setup.
- If a service is behind a reverse proxy, load balancer, NAT gateway, or CDN, confirm logs contain the real client address before enabling bans. Blocking a proxy address can affect all users.
- On multi-node services, a local ban affects only the host where it is installed unless you deliberately configure coordinated enforcement.
- Do not add shared or untrusted networks to `ignoreip`. Keep trusted network ranges narrow and managed.

## Troubleshooting

- **Jail is missing:** inspect `fail2ban-client status`, the jail's `enabled` setting, and `journalctl -u fail2ban`.
- **Jail starts but detects nothing:** inspect the effective `logpath` and `backend` with `fail2ban-client -d`; compare them with actual failed-authentication entries.
- **Log file is missing:** use the distribution's packaged jail defaults or configure the correct path/backend for the service. Do not create a blank file as a workaround.
- **Firewall action fails:** verify which firewall manager is active and inspect the packaged Fail2Ban action files before overriding `banaction`.
- **Legitimate users are banned:** unban after verifying the address and investigate shared NAT, log parsing, retry thresholds, and ban duration.

## Unban an address

```sh
sudo fail2ban-client set sshd unbanip 203.0.113.25
```

Replace the example IP and jail with the verified address and affected jail.
