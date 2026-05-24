# Workspace prod - AWS

Dokumentasi infra workspace `prod` pada provider AWS.

## Instance

| Property | Nilai |
|---|---|
| Instance type | `t3.micro` |
| vCPU / RAM | 2 / 1 GiB |
| Count | 3 |
| AMI | Ubuntu 26.04 Resolute amd64 |
| EIP | Ya (Elastic IP static) |
| Region | `us-east-1` |

## Network posture

```mermaid
flowchart LR
    Internet["Internet\n0.0.0.0/0"]

    subgraph SG["Security Group\nbasic-ec2-web-ssh-prod"]
      Default["22 SSH\n80 HTTP\n443 HTTPS"]
      NoExtra["extra_ingress_rules = []\ntidak ada port tambahan"]
    end

    subgraph EC2["EC2 prod (x3)"]
      Docker["Docker Engine"]
      Traefik["Traefik :80/:443"]
    end

    Outbound["Outbound\nall traffic open"]

    Internet --> Default
    Default --> Docker
    Docker --> Traefik
    EC2 --> Outbound
    NoExtra -.->|blocked| Internet
```

### Inbound default

| Port | Service | CIDR |
|---:|---|---|
| `22` | SSH | `0.0.0.0/0` |
| `80` | HTTP | `0.0.0.0/0` |
| `443` | HTTPS | `0.0.0.0/0` |

### Extra ingress

```text
Tidak ada. extra_ingress_rules = []
```

Akses ke Grafana, Portainer, Prometheus, database, dan service internal sebaiknya lewat Traefik reverse proxy via HTTP/HTTPS, bukan direct port.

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

    User->>Ansible: ansible-playbook site.yml --limit prod
    Ansible->>EC2: install Docker Engine
    Ansible->>EC2: install Docker Compose plugin
    Note over EC2: NVM tidak diinstall (install_nvm_lts=false)
    User->>Ansible: ansible-playbook playbooks/deploy-traefik.yml --limit prod
    Ansible->>EC2: deploy Traefik
```

### Variable prod

`inventory/group_vars/prod.yml`: empty, semua pakai default dari `group_vars/all.yml`.

### Run playbook

```bash
ansible-playbook site.yml --limit prod
ansible-playbook playbooks/deploy-traefik.yml --limit prod
```

## Akses service di prod

Karena tidak ada extra direct port, akses service harus lewat Traefik:

```mermaid
flowchart LR
    Browser["Browser"] -->|":80/:443"| Traefik["Traefik"]
    Traefik -->|"/grafana"| Grafana["Grafana :3000\ninternal only"]
    Traefik -->|"/portainer"| Portainer["Portainer :9443\ninternal only"]
    Traefik -->|"/prometheus"| Prometheus["Prometheus :9090\ninternal only"]
```

Service listen di internal Docker network, Traefik route berdasarkan path prefix.

## Mental model

```text
prod = rumah utama, jangan expose port mentah, arahkan lewat reverse proxy
```
