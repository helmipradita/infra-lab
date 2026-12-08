# Infra Lab — AWS Provisioning & Server Automation

[![CI](https://github.com/helmipradita/infra-lab/actions/workflows/ci.yml/badge.svg)](https://github.com/helmipradita/infra-lab/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Modular **Terraform** + **Ansible** lab for provisioning hardened AWS EC2 environments (`dev`, `qa`, `prod`) and deploying a Docker-based observability stack (Grafana, Prometheus, Loki, Grafana Alloy, cAdvisor, Node Exporter, Portainer Agent).

---

## Architecture

```mermaid
flowchart LR
    TF[Terraform<br/>dev / qa / prod workspaces] -->|EC2, Security Group, EIP| AWS[AWS EC2<br/>us-east-1 default VPC]
    AWS -->|SSH inventory| ANS[Ansible Playbooks]
    ANS -->|Baseline| R1[os_baseline · unattended_upgrades<br/>ssh_hardening · swap · docker · compose · nvm_lts]
    ANS -->|Observability| R2[monitoring_stack<br/>Grafana :3000 · Prometheus :9090 · Loki · Alloy]
    ANS -->|Management| R3[portainer_agent :9001]
```

---

## Repository Structure

```text
infra-lab/
├── Makefile                    # Unified Terraform & Ansible workflows
├── terraform/
│   ├── main.tf                 # EC2 instances, security group, optional EIPs
│   ├── variables.tf            # Input variables & safe defaults
│   ├── locals.tf               # Resolved SSH & extra ingress CIDRs
│   ├── outputs.tf              # Public/private IPs & EIPs
│   ├── envs/
│   │   ├── dev.tfvars          # 1x c7i-flex.large, EIP, 3000/9090/9001 ingress
│   │   ├── qa.tfvars           # 2x t3.micro, 3000/9090 ingress
│   │   └── prod.tfvars         # 3x t3.micro, EIP, 32 GiB gp3, strict ingress
│   ├── terraform.tfvars.example
│   └── docs/                   # Step-by-step Terraform guides
└── ansible/
    ├── site.yml                # Host bootstrap & hardening playbook
    ├── playbooks/
    │   ├── deploy-monitoring.yml
    │   └── deploy-portainer-agent.yml
    ├── inventory/
    │   ├── hosts.example
    │   └── group_vars/         # Shared & per-env vars (all, dev, qa, prod)
    ├── roles/
    │   ├── os_baseline/
    │   ├── unattended_upgrades/
    │   ├── ssh_hardening/
    │   ├── swap/
    │   ├── docker/
    │   ├── compose/
    │   ├── nvm_lts/
    │   ├── portainer_agent/
    │   └── monitoring_stack/
    └── docs/
```

---

## Workspace Posture

| Workspace | Instances | Type | Root Volume | EIP | Extra Ingress Ports |
| :--- | :---: | :--- | :--- | :---: | :--- |
| `dev` | `1` | `c7i-flex.large` | `16 GiB` gp3 (encrypted) | Yes | `3000` (Grafana), `9090` (Prometheus), `9001` (Portainer Agent) |
| `qa` | `2` | `t3.micro` | `16 GiB` gp3 (encrypted) | No | `3000` (Grafana), `9090` (Prometheus) |
| `prod` | `3` | `t3.micro` | `32 GiB` gp3 (encrypted) | Yes | None (`22`, `80`, `443` only) |

---

## Prerequisites

- **Terraform** `>= 1.6.0` (`hashicorp/aws ~> 5.0`)
- **Ansible** `>= 2.15`
- **GNU Make** and configured AWS CLI credentials (`AWS_PROFILE=personal` by default)

---

## Quick Start

### 1. Provision Infrastructure (Terraform)

```bash
# Format & validate
make terraform-fmt
make terraform-validate

# Initialize & plan dev workspace (set trusted_cidr_blocks & key_name via *.auto.tfvars or TF_VAR_*)
make terraform-dev-init
make terraform-dev-plan
make terraform-dev-apply
```

Available workspace targets replace `dev` with `qa` or `prod`:
`terraform-{dev,qa,prod}-{init,workspace,plan,apply,destroy}`.

### 2. Configure Hosts & Monitoring (Ansible)

```bash
# Copy example inventory and add provisioned public IPs
cp ansible/inventory/hosts.example ansible/inventory/hosts

# Validate connectivity & playbook syntax
make ansible-dev-syntax
make ansible-dev-ping

# Run full dev bootstrap + observability + Portainer Agent
make ansible-dev-deploy
```

Individual playbooks: `make ansible-dev-bootstrap`, `make ansible-dev-monitoring`, `make ansible-dev-portainer`.

---

## Documentation

- [Terraform Guides](terraform/docs/README.md) — workspace design, EIP toggles, DNS automation, and Makefile reference
- [Ansible Guides](ansible/docs/README.md) — role responsibilities and host playbooks

---

## License

MIT — see [LICENSE](LICENSE).
