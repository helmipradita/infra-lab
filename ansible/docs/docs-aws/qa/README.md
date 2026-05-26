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
      Extra["Extra ports\n3000 Grafana\n9090 Prometheus"]
    end

    subgraph EC2["EC2 qa"]
      Docker["Docker Engine"]
      Grafana["Grafana :3000"]
      Prometheus["Prometheus :9090"]
    end

    Internet --> Default
    Internet --> Extra
    Default --> Docker
    Extra --> Docker
    Docker --> Grafana
    Docker --> Prometheus
```

## Extra ingress

| Port | Service | Note |
|---:|---|---|
| `3000` | Grafana UI | Validasi metrics |
| `9090` | Prometheus UI | Validasi scrape targets |

Portainer Agent tidak dibuka di `qa` sampai source CIDR Portainer Server central jelas.

## Ansible bootstrap dan deploy

```bash
ansible-playbook site.yml --limit qa
ansible-playbook playbooks/deploy-monitoring.yml --limit qa
```

Jika nanti ingin QA dikelola dari Portainer central, buka port `9001` hanya untuk source CIDR Portainer Server central lalu jalankan `deploy-portainer-agent.yml`.

## Mental model

```text
qa = ruang uji, cukup buka pintu yang dibutuhkan untuk validasi dan observability
```
