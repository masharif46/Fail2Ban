# Contributing

Changes should keep the configuration explicit, portable, and safe to review.

## Before proposing a change

- Explain the service, OS family, and Fail2Ban behavior the change addresses.
- Prefer built-in filters and packaged firewall actions over custom regexes or shell actions.
- Keep optional jails disabled in examples unless a service is guaranteed to exist.
- Document required log sources, expected false positives, and rollback steps.
- Do not commit live IP allowlists, credentials, private hostnames, or production logs.

## Configuration review

For each changed jail, reviewers should confirm the filter name exists in supported package versions, the log backend/path is valid, the action matches the host firewall, and the retry/ban settings are appropriate. Validate on a disposable host or test VM before production use, and record the OS and Fail2Ban versions used.

## Pull request description

Include the problem, affected platform/service, configuration impact, validation performed, and any operator action required after upgrade.
