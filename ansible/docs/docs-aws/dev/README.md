# Workspace dev - AWS

Dokumentasi infra workspace `dev` pada provider AWS.

## Instance

| Property | Nilai |
|---|---|
| Instance type | `c7i-flex.large` |
| vCPU / RAM | 2 / 4 GiB |
| Count | 1 |
| AMI | Ubuntu 26.04 Resolute amd64 |
| EIP | Tidak (public IP ephemeral) |
| Region | `us-east-1` |

## Network posture

```mermaid
flowchart LR
    Internet["Internet\n0.0.0.0/0"]

    subgraph SG["Security Group\nbasic-ec2-web-ssh-dev"]
      Default["22 SSH\n80 HTTP\n443 HTTPS"]
      Extra["Extra lab ports\n17 ports terbuka"]
    end

    subgraph EC2["EC2 dev"]
      Docker["Docker Engine"]
      Traefik["Traefik :80/:443"]
      Portainer["Portainer :9443"]
      Grafana["Grafana :3000"]
      Prometheus["Prometheus :9090"]
    end

    Outbound["Outbound\nall traffic open"]

    Internet --> Default
    Internet --> Extra
    Default --> Docker
    Extra --> Docker
    Docker --> Traefik
    Docker --> Portainer
    Docker --> Grafana
    Docker --> Prometheus
    EC2 --> Outbound
```

### Inbound default

| Port | Service | CIDR |
|---:|---|---|
| `22` | SSH | `0.0.0.0/0` |
| `80` | HTTP | `0.0.0.0/0` |
| `443` | HTTPS | `0.0.0.0/0` |

### Extra ingress (lab ports)

| Port | Service |
|---:|---|
| `3000` | Grafana UI |
| `9090` | Prometheus UI |
| `9080` | Promtail metrics |
| `3100` | Loki API |
| `9100` | Node Exporter |
| `12345` | Grafana Alloy UI |
| `4317` | OTLP gRPC |
| `4318` | OTLP HTTP |
| `3200` | Tempo HTTP |
| `9095` | Tempo gRPC |
| `5432` | PostgreSQL |
| `3306` | MySQL |
| `6379` | Redis |
| `5540` | Redis Insight |
| `5050` | pgAdmin |
| `9443` | Portainer HTTPS |
| `9000` | Portainer HTTP legacy |

### Outbound

```text
All traffic, all protocols, all ports -> 0.0.0.0/0
```

## Ansible bootstrap

```mermaid
sequenceDiagram
    participant User
    participant Ansible
    participant EC2

    User->>Ansible: ansible-playbook site.yml --limit dev
    Ansible->>EC2: install Docker Engine
    Ansible->>EC2: install Docker Compose plugin
    Ansible->>EC2: install NVM + Node.js LTS
    User->>Ansible: ansible-playbook playbooks/deploy-traefik.yml --limit dev
    Ansible->>EC2: deploy Traefik
    User->>Ansible: ansible-playbook playbooks/deploy-portainer.yml --limit dev
    Ansible->>EC2: deploy Portainer
    User->>Ansible: ansible-playbook playbooks/deploy-monitoring.yml --limit dev
    Ansible->>EC2: deploy Grafana + Prometheus + Exporters
```

### Variable dev

`inventory/group_vars/dev.yml`:

```yaml
install_nvm_lts: true  # dev butuh Node.js
```

Sisanya pakai default dari `group_vars/all.yml`.

### Run playbook

```bash
# Bootstrap dasar
ansible-playbook site.yml --limit dev

# Deploy app stacks
ansible-playbook playbooks/deploy-traefik.yml --limit dev
ansible-playbook playbooks/deploy-portainer.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## Mental model

```text
dev = bengkel lab, banyak pintu dibuka supaya gampang coba-coba dan debug
```
