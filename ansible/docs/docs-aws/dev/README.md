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
    Local["Local device\nPortainer Server"]

    subgraph SG["Security Group\nbasic-ec2-web-ssh-dev"]
      Default["22 SSH\n80 HTTP\n443 HTTPS"]
      Extra["Extra lab ports\n3000, 9090, 9001"]
    end

    subgraph EC2["EC2 dev"]
      Docker["Docker Engine"]
      Agent["Portainer Agent :9001"]
      Grafana["Grafana :3000"]
      Prometheus["Prometheus :9090\n/rules + /alerts"]
    end

    Internet --> Default
    Internet --> Extra
    Default --> Docker
    Extra --> Docker
    Docker --> Agent
    Docker --> Grafana
    Docker --> Prometheus
    Local --> Agent
```

## Extra ingress lab ports

| Port | Service |
|---:|---|
| `3000` | Grafana UI |
| `9090` | Prometheus UI |
| `9001` | Portainer Agent lab access |

Port `9001` sementara dibuka dari `0.0.0.0/0` untuk lab karena Portainer Server central berjalan di device local dan public IP bisa berubah. Untuk lebih aman, ubah ke `IP_KAMU/32`.

## Ansible bootstrap dan deploy

```bash
ansible-playbook site.yml --limit dev
ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## Akses service

```text
http://<public-ip>:9001   # Portainer Agent, add dari Portainer Server central
http://<public-ip>:3000   # Grafana
http://<public-ip>:9090   # Prometheus
```

## Prometheus alerting lab

Prometheus native alert rules aktif di dev untuk belajar state alert tanpa Alertmanager.

```text
http://<public-ip>:9090/rules
http://<public-ip>:9090/alerts
```

```mermaid
flowchart LR
    Rule["infra-lab.rules.yml"] --> Prom["Prometheus :9090"]
    Prom --> Inactive["inactive"]
    Prom --> Pending["pending"]
    Prom --> Firing["firing"]
```

Untuk demo controlled test, stop `node-exporter` sebentar lewat Portainer atau Docker CLI. Alert `PrometheusTargetDown` akan masuk `pending`, lalu `firing` setelah durasi `for` terpenuhi.

## Mental model

```text
dev = bengkel lab, hanya port yang sedang dipakai dibuka
```
