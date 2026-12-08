# Security Policy

## Reporting a Vulnerability

If you discover a security issue in this repository, please report it responsibly via email at **helmipraditaa@gmail.com** instead of opening a public issue.

## Repository Security Practices

- Never commit `terraform.tfvars`, `*.auto.tfvars`, `terraform.tfstate*`, SSH private keys, or live `ansible/inventory/hosts` files (all are excluded via `.gitignore`).
- Always restrict `trusted_cidr_blocks` and `ssh_cidr_blocks` to trusted IP ranges rather than `0.0.0.0/0`.
- Baseline host hardening is enforced via `ansible/roles/ssh_hardening` and `ansible/roles/unattended_upgrades`.
