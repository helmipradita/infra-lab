# Ansible untuk Provider AWS

Ansible dipakai untuk bootstrap EC2 setelah Terraform membuat infrastruktur AWS.

## Gambaran besar

```mermaid
sequenceDiagram
    participant TF as Terraform
    participant ANS as Ansible
    participant EC2 as EC2 Ubuntu
    participant Docker as Docker Engine
    participant Stack as App Stacks

    TF->>EC2: create instance + SG + EIP
    TF-->>ANS: output public_ips
    ANS->>EC2: site.yml (docker + compose + optional nvm)
    ANS->>EC2: deploy-traefik.yml
    ANS->>EC2: deploy-portainer.yml
    ANS->>EC2: deploy-monitoring.yml
    EC2->>Docker: Docker Engine + Compose ready
    EC2->>Stack: Traefik + Portainer + Grafana + Prometheus running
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
      Docker["docker\ninstall Docker Engine"]
      Compose["compose\ninstall Compose plugin"]
      NVM["nvm_lts\noptional Node.js LTS"]
    end

    subgraph AppStacks["playbooks/deploy-*.yml"]
      Traefik["traefik\nreverse proxy"]
      Portainer["portainer\nDocker management UI"]
      Monitoring["monitoring_stack\nGrafana + Prometheus + Exporters"]
    end

    Docker --> Compose --> NVM
    NVM -.-> Traefik --> Portainer
    Traefik --> Monitoring
```

| Role | Fungsi | Variable source |
|---|---|---|
| `docker` | Install Docker Engine via APT | `group_vars/all.yml` (`docker_apt_arch`) |
| `compose` | Install Docker Compose v2 plugin | - |
| `nvm_lts` | Install NVM + Node.js LTS | `group_vars/all.yml` (`nvm_version`, `node_lts_alias`) |
| `traefik` | Deploy Traefik reverse proxy | `group_vars/all.yml` (`traefik_*`) |
| `portainer` | Deploy Portainer management UI | `group_vars/all.yml` (`traefik_network_name`) |
| `monitoring_stack` | Deploy Grafana + Prometheus + Exporters | `group_vars/all.yml` (`traefik_*`) |

## Playbooks

| Playbook | Fungsi | Run |
|---|---|---|
| `site.yml` | Bootstrap dasar: Docker + Compose + optional NVM | `ansible-playbook site.yml --limit dev` |
| `playbooks/deploy-traefik.yml` | Deploy Traefik reverse proxy | `ansible-playbook playbooks/deploy-traefik.yml --limit dev` |
| `playbooks/deploy-portainer.yml` | Deploy Portainer management UI | `ansible-playbook playbooks/deploy-portainer.yml --limit dev` |
| `playbooks/deploy-monitoring.yml` | Deploy monitoring stack | `ansible-playbook playbooks/deploy-monitoring.yml --limit dev` |

## Variable source of truth

```mermaid
flowchart TB
    ALL["group_vars/all.yml\ndefaults untuk semua workspace"] --> DEV["group_vars/dev.yml\ninstall_nvm_lts: true"]
    ALL --> QA["group_vars/qa.yml\n(empty, pakai defaults)"]
    ALL --> PROD["group_vars/prod.yml\n(empty, pakai defaults)"]

    style ALL fill:#4a9,stroke:#333
    style DEV fill:#6cf,stroke:#333
    style QA fill:#fc6,stroke:#333
    style PROD fill:#f66,stroke:#333
```

Semua variable Ansible hidup di `group_vars/`. Role `defaults/` sengaja kosong karena semua project saat ini hanya 1 repo.

## OS support

Saat ini hanya Ubuntu. Kalau nanti pakai Amazon Linux, Ansible bisa handle via conditional:

```yaml
- name: Install Docker (Debian/Ubuntu)
  when: ansible_os_family == "Debian"
  ...

- name: Install Docker (Amazon Linux)
  when: ansible_os_family == "RedHat"
  ...
```

Tidak perlu folder terpisah per OS karena beda OS itu variable Ansible, bukan domain dokumentasi.

## Workspace detail

| Workspace | Link | Posture |
|---|---|---|
| `dev` | [dev/README.md](dev/README.md) | Longgar, semua lab ports, NVM aktif |
| `qa` | [qa/README.md](qa/README.md) | Terbatas, hanya observability admin UI |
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
10. [09-traefik-reverse-proxy.md](09-traefik-reverse-proxy.md)
11. [10-port-forwarding-vs-reverse-proxy.md](10-port-forwarding-vs-reverse-proxy.md)
12. [11-playbooks-roles-and-jinja-templates.md](11-playbooks-roles-and-jinja-templates.md)
