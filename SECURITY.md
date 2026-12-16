# Security policy

This repository contains example Fail2Ban configuration. It is not a managed security service and cannot verify the firewall, logs, or application behavior on a target host.

## Reporting a vulnerability

Please do not publish credentials, private logs, or exploitable details in a public issue. Use GitHub's private vulnerability reporting feature for this repository if it is enabled. Otherwise, contact a repository maintainer privately before disclosing details publicly.

## Safe deployment

Review every jail and firewall action before deployment. Keep a recovery session open while changing SSH or firewall policy. Test log matching and ban behavior on a non-production host first, especially for services behind proxies or shared NAT.
