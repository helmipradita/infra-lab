# Workspace qa - AWS

Dokumentasi infra workspace `qa` pada provider AWS.

## Instance

| Property | Nilai |
|---|---|
| Instance type | `t3.micro` |
| vCPU / RAM | 2 / 1 GiB |
| Count | 2 |
| AMI | Ubuntu 26.04 Resolute amd64 |
| EIP | Tidak (public IP ephemeral) |
| Region | `us-east-1` |

## Network posture

```mermaid
flowchart LR
    Internet["Internet\n0.0.0.0/0"]

    subgraph SG["Security Group\nbasic-ec2-web-ssh-qa"]
      Default["22 SSH\n80 HTTP\n443 HTTPS"]
      Extra["Extra ports\n3000 Grafana\n9090 Prometheus\n9443 Portainer"]
    end

    subgraph EC2["EC2 qa (x2)"]
      Docker["Docker Engine"]
      Traefik["Traefik :80/:443"]
      Grafana["Grafana :3000"]
      Prometheus["Prometheus :9090"]
      Portainer["Portainer :9443"]
    end

    Outbound["Outbound\nall traffic open"]

    Internet --> Default
    Internet --> Extra
    Default --> Docker
    Extra --> Docker
    Docker --> Traefik
    Docker --> Grafana
    Docker --> Prometheus
    Docker --> Portainer
    EC2 --> Outbound
```

### Inbound default

| Port | Service | CIDR |
|---:|---|---|
| `22` | SSH | `0.0.0.0/0` |
| `80` | HTTP | `0.0.0.0/0` |
| `443` | HTTPS | `0.0.0.0/0` |

### Extra ingress

| Port | Service | Note |
|---:|---|---|
| `3000` | Grafana UI | Validasi dashboard |
| `9090` | Prometheus UI | Validasi metrics |
| `9443` | Portainer HTTPS | Validasi Docker management |

Port berikut **tidak dibuka langsung** di qa (berbeda dari dev):

```text
9080, 3100, 9100, 12345, 4317, 4318, 3200, 9095
5432, 3306, 6379, 5540, 5050, 9000
```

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

    User->>Ansible: ansible-playbook site.yml --limit qa
    Ansible->>EC2: install Docker Engine
    Ansible->>EC2: install Docker Compose plugin
    Note over EC2: NVM tidak diinstall (install_nvm_lts=false)
    User->>Ansible: ansible-playbook playbooks/deploy-traefik.yml --limit qa
    Ansible->>EC2: deploy Traefik
    User->>Ansible: ansible-playbook playbooks/deploy-portainer.yml --limit qa
    Ansible->>EC2: deploy Portainer
    User->>Ansible: ansible-playbook playbooks/deploy-monitoring.yml --limit qa
    Ansible->>EC2: deploy Grafana + Prometheus + Exporters
```

### Variable qa

`inventory/group_vars/qa.yml`: empty, semua pakai default dari `group_vars/all.yml`.

### Run playbook

```bash
ansible-playbook site.yml --limit qa
ansible-playbook playbooks/deploy-traefik.yml --limit qa
ansible-playbook playbooks/deploy-portainer.yml --limit qa
ansible-playbook playbooks/deploy-monitoring.yml --limit qa
```

## Mental model

```text
qa = ruang uji, cukup buka pintu yang dibutuhkan untuk validasi dan observability
```
