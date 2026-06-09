# 10 - Dev Workspace Current Config

Dokumen ini merangkum konfigurasi workspace `dev` saat ini.

## Terraform workspace

```bash
make terraform-dev-plan
```

## Instance

| Property | Nilai |
|---|---|
| Environment | `dev` |
| Instance type | `c7i-flex.large` |
| Instance count | `1` |
| EIP | `true` |
| Root volume | 16 GiB gp3 |
| AMI | Ubuntu 26.04 Resolute amd64 |

## Inbound default

Default inbound dari variables:

| Service | Port | Protocol | CIDR |
|---|---:|---|---|
| SSH | `22` | TCP | `0.0.0.0/0` |
| HTTP | `80` | TCP | `0.0.0.0/0` |
| HTTPS | `443` | TCP | `0.0.0.0/0` |

## Extra inbound dev

| Service | Port | Protocol | CIDR |
|---|---:|---|---|
| Grafana UI | `3000` | TCP | `trusted_cidr_blocks` |
| Prometheus UI | `9090` | TCP | `trusted_cidr_blocks` |
| Portainer Agent lab access | `9001` | TCP | `trusted_cidr_blocks` |

`trusted_cidr_blocks` dev saat ini berisi tiga source `/32`, sehingga port lab tidak lagi memakai `0.0.0.0/0` untuk extra ingress.

## Outbound rules dev

Outbound:

```text
All traffic allowed
```

Detail:

| Direction | Protocol | Port | CIDR |
|---|---|---|---|
| Outbound | All protocols | All ports | `0.0.0.0/0` |

## Network posture `dev` vs workspace lain

```mermaid
flowchart TB
    subgraph DEV["dev posture"]
      DDef["Default: 22, 80, 443"]
      DExtra["Extra: 3000, 9090, 9001"]
      DOut["Outbound: open"]
    end

    subgraph QA["qa posture"]
      QDef["Default: 22, 80, 443"]
      QExtra["Extra: 3000, 9090"]
      QOut["Outbound: open"]
    end

    subgraph PROD["prod posture"]
      PDef["Default: 22, 80, 443"]
      PExtra["Extra: kosong []"]
      POut["Outbound: open"]
    end
```

## Kesimpulan dev saat ini

```text
1x EC2 c7i-flex.large
2 vCPU
4 GiB RAM
16 GiB gp3 disk
Ubuntu AMI ami-091138d0f0d41ff90
Public IP enabled
Elastic IP enabled
SG: basic-ec2-web-ssh-dev
Inbound: SSH, HTTP, HTTPS + Grafana 3000 + Prometheus 9090 + Portainer Agent 9001
Outbound: all traffic ke 0.0.0.0/0
```

## Catatan keamanan

Konfigurasi `dev` masih dibuat untuk eksperimen, tetapi extra ingress lab sudah dibatasi lewat `trusted_cidr_blocks` berisi source `/32`.

Untuk pemakaian yang lebih aman, pastikan semua source CIDR sensitif tetap berupa IP admin atau management host:

```hcl
trusted_cidr_blocks = ["IP_KAMU/32"]
```
