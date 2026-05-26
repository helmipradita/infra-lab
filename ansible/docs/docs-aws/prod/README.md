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
      NoExtra["extra_ingress_rules = []\ntidak ada direct lab ports"]
    end

    subgraph EC2["EC2 prod"]
      Docker["Docker Engine"]
    end

    Internet --> Default
    Default --> Docker
    NoExtra -.->|direct app ports blocked| Internet
```

## Inbound default

| Port | Service | CIDR |
|---:|---|---|
| `22` | SSH | `0.0.0.0/0` |
| `80` | HTTP | `0.0.0.0/0` |
| `443` | HTTPS | `0.0.0.0/0` |

## Extra ingress

```text
Tidak ada. extra_ingress_rules = []
```

Direct app ports seperti `3000`, `9001`, dan `9090` tidak dibuka di prod saat ini.

## Ansible bootstrap

```bash
ansible-playbook site.yml --limit prod
```

`inventory/group_vars/prod.yml` kosong, semua pakai default dari `group_vars/all.yml`.

## Mental model

```text
prod = rumah utama, jangan expose port mentah kecuali sudah ada keputusan akses yang jelas
```
