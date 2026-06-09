# Ansible untuk Provider AWS

Ansible dipakai untuk bootstrap EC2 setelah Terraform membuat infrastruktur AWS.

## Gambaran besar

```mermaid
sequenceDiagram
    participant TF as Terraform
    participant ANS as Ansible
    participant EC2 as EC2 Ubuntu
    participant Docker as Docker Engine
    participant Local as Local Portainer Server

    TF->>EC2: create instance + SG + optional EIP
    TF-->>ANS: output public_ips
    ANS->>EC2: site.yml (OS baseline + security updates + SSH hardening + swap + docker + compose + optional nvm)
    ANS->>EC2: deploy-portainer-agent.yml
    ANS->>EC2: deploy-monitoring.yml
    EC2->>Docker: Docker Engine + Compose ready
    Local->>EC2: connect to Portainer Agent :9001
```

## Infra AWS yang dipakai

| Komponen | Nilai |
|---|---|
| Region | `us-east-1` |
| AMI | Ubuntu 26.04 Resolute amd64 |
| VPC | Default VPC |
| OS Family | `Debian` (Ansible auto-detect) |
| SSH user | `ubuntu` |
| SSH key | `~/.ssh/your-aws-key-pair` |

## Roles

```mermaid
flowchart LR
    subgraph Bootstrap["site.yml"]
      OS["os_baseline\npackages + timezone"]
      Upgrades["unattended_upgrades\nsecurity updates"]
      SSH["ssh_hardening\nkey-based SSH"]
      Swap["swap\n/swapfile"]
      Docker["docker\ninstall Docker Engine"]
      Compose["compose\ninstall Compose plugin"]
      NVM["nvm_lts\noptional Node.js LTS"]
    end

    subgraph AppStacks["playbooks/deploy-*.yml"]
      Agent["portainer_agent\nAgent :9001"]
      Monitoring["monitoring_stack\nGrafana :3000 + Prometheus :9090 + Logs + Alert rules"]
    end

    Local["Local device\nPortainer Server"] --> Agent
    OS --> Upgrades --> SSH --> Swap --> Docker --> Compose --> NVM
    NVM -.-> Agent
    NVM -.-> Monitoring
```

| Role | Fungsi | Variable source |
|---|---|---|
| `os_baseline` | Install package dasar, timezone, time sync | `group_vars/all.yml` (`os_baseline_*`) |
| `unattended_upgrades` | Enable automatic security updates | `group_vars/all.yml` (`unattended_upgrades_*`) |
| `ssh_hardening` | Disable SSH password/root login, keep public key auth | `group_vars/all.yml` (`ssh_*`) |
| `swap` | Setup swapfile untuk instance kecil | `group_vars/all.yml` (`swap_*`) |
| `docker` | Install Docker Engine via APT | `group_vars/all.yml` (`docker_apt_arch`) |
| `compose` | Install Docker Compose v2 plugin | - |
| `nvm_lts` | Install NVM + Node.js LTS | `group_vars/all.yml` (`nvm_version`, `node_lts_alias`) |
| `portainer_agent` | Deploy Portainer Agent direct port `9001` | - |
| `monitoring_stack` | Deploy Grafana + Prometheus + Exporters + Loki/Alloy logs + Prometheus alert rules | `group_vars/all.yml` |

## Playbooks

| Playbook | Fungsi | Run |
|---|---|---|
| `site.yml` | Bootstrap dasar: OS baseline + security updates + SSH hardening + swap + Docker + Compose + optional NVM | `ansible-playbook site.yml --limit dev` |
| `playbooks/deploy-portainer-agent.yml` | Deploy Portainer Agent | `ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev` |
| `playbooks/deploy-monitoring.yml` | Deploy monitoring stack | `ansible-playbook playbooks/deploy-monitoring.yml --limit dev` |

## Makefile quick reference

Dari root repo, target dev tersedia sebagai shortcut command Ansible:

```bash
make ansible-dev-ping
make ansible-dev-syntax
make ansible-dev-bootstrap
make ansible-dev-monitoring
make ansible-dev-portainer
make ansible-dev-deploy
```

```mermaid
flowchart LR
    DevPing["ansible-dev-ping"] --> DevSyntax["ansible-dev-syntax"]
    DevSyntax --> DevDeploy["ansible-dev-deploy"]
    DevDeploy --> Site["site.yml\nBaseline + Docker + Compose + NVM"]
    DevDeploy --> Monitoring["deploy-monitoring.yml\nGrafana + Prometheus + Exporters"]
    DevDeploy --> Agent["deploy-portainer-agent.yml\nPortainer Agent"]
```

Detail target lihat [../../README.md](../../README.md).

## Direct service URLs

```text
http://<public-ip>:9001   # Portainer Agent, dipakai dari Portainer Server central
http://<public-ip>:3000   # Grafana
http://<public-ip>:9090   # Prometheus
```

Loki dan Alloy berjalan internal di Docker network monitoring; akses logs lewat Grafana Explore dengan datasource Loki.

Portainer Server UI tidak diinstall di EC2 target. UI Portainer berjalan di device local, lalu connect ke agent EC2 lewat `<public-ip>:9001`.

## Variable source of truth

```mermaid
flowchart TB
    ALL["group_vars/all.yml\ndefaults untuk semua workspace"] --> DEV["group_vars/dev.yml\nNVM on, auto reboot on, swap 1 GiB"]
    ALL --> QA["group_vars/qa.yml\nNVM on, auto reboot off, swap 1 GiB"]
    ALL --> PROD["group_vars/prod.yml\nNVM on, auto reboot off, swap 2 GiB"]
```

Semua variable Ansible hidup di `group_vars/`. Role `defaults/` sengaja kosong karena semua project saat ini hanya 1 repo.

## Workspace detail

| Workspace | Link | Posture |
|---|---|---|
| `dev` | [dev/README.md](dev/README.md) | Lab, Grafana/Prometheus/Portainer Agent via CIDR Terraform |
| `qa` | [qa/README.md](qa/README.md) | Terbatas, hanya observability UI |
| `prod` | [prod/README.md](prod/README.md) | Ketat, tidak ada extra direct lab ports |

## Referensi konsep dan detail

1. [00-ansible-overview.md](00-ansible-overview.md)
2. [01-file-order-and-reading-flow.md](01-file-order-and-reading-flow.md)
3. [02-folder-structure.md](02-folder-structure.md)
4. [03-inventory-and-group-vars.md](03-inventory-and-group-vars.md)
5. [04-edit-workflow.md](04-edit-workflow.md)
6. [05-docker-and-compose-role.md](05-docker-and-compose-role.md)
7. [06-nvm-lts-role.md](06-nvm-lts-role.md)
8. [07-runbook-from-terraform-output.md](07-runbook-from-terraform-output.md)
9. [08-ansible-enhancement-checklist.md](08-ansible-enhancement-checklist.md)
10. [09-direct-service-access.md](09-direct-service-access.md)
11. [10-playbooks-roles-and-jinja-templates.md](10-playbooks-roles-and-jinja-templates.md)
12. [11-grafana-alerting-plan.md](11-grafana-alerting-plan.md)
13. [12-vm-baseline-hardening.md](12-vm-baseline-hardening.md)
