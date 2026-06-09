# 11 - Workspace Network Posture

Dokumen ini menggambarkan pembeda network posture untuk workspace `dev`, `qa`, dan `prod`.

## Ringkasan posture saat ini

| Workspace | Default inbound | Extra inbound | Outbound | Makna |
|---|---|---|---|---|
| `dev` | SSH, HTTP, HTTPS | Grafana, Prometheus, Portainer Agent | Open | Lab/debug direct ports |
| `qa` | SSH, HTTP, HTTPS | Grafana, Prometheus | Open | Validasi observability |
| `prod` | SSH, HTTP, HTTPS | Tidak ada | Open | Public surface paling kecil |

Default inbound berasal dari `variables.tf`:

```text
22   SSH
80   HTTP
443  HTTPS
```

SSH source CIDR dikontrol dengan `ssh_cidr_blocks`. Jika `ssh_cidr_blocks = null`, Terraform fallback ke `trusted_cidr_blocks`.

`dev` saat ini memakai `trusted_cidr_blocks` berisi beberapa IP admin `/32`. `qa` dan `prod` belum override `ssh_cidr_blocks`, sehingga masih mengikuti default/fallback variable sampai IP admin final ditentukan.

Kalau sudah punya IP admin tetap, `qa` dan `prod` bisa dibuat lebih aman dengan:

```hcl
ssh_cidr_blocks = ["IP_KAMU/32"]
```

## Diagram inbound per workspace

```mermaid
flowchart TB
    Internet["Internet\n0.0.0.0/0"]

    subgraph DefaultInbound["Default inbound dari variables.tf"]
      SSH["22 SSH"]
      HTTP["80 HTTP"]
      HTTPS["443 HTTPS"]
    end

    subgraph DevExtra["dev extra_ingress_rules"]
      DevGrafana["3000 Grafana"]
      DevPrometheus["9090 Prometheus"]
      DevAgent["9001 Portainer Agent\nlab-only 0.0.0.0/0"]
    end

    subgraph QaExtra["qa extra_ingress_rules"]
      QaGrafana["3000 Grafana"]
      QaPrometheus["9090 Prometheus"]
    end

    subgraph ProdExtra["prod extra_ingress_rules"]
      ProdNone["kosong\n[]"]
    end

    Internet --> SSH
    Internet --> HTTP
    Internet --> HTTPS
    Internet --> DevGrafana
    Internet --> DevPrometheus
    Internet --> DevAgent
    Internet --> QaGrafana
    Internet --> QaPrometheus
    Internet -.-> ProdNone
```

## `dev`: lab direct ports

Source file:

```text
terraform/envs/dev.tfvars
```

Port tambahan `dev`:

| Service | Port | Fungsi |
|---|---:|---|
| Grafana UI | `3000` | Metrics UI |
| Prometheus UI | `9090` | Metrics UI/API |
| Portainer Agent | `9001` | Endpoint untuk Portainer Server central di device local |

Portainer Agent `9001` di `dev` sementara dibuka dari `0.0.0.0/0` untuk lab/debug karena public IP local device bisa berubah. Untuk penggunaan yang lebih aman, ganti ke `IP_KAMU/32`.

## `qa`: observability only

Source file:

```text
terraform/envs/qa.tfvars
```

Port tambahan `qa`:

| Service | Port | Fungsi |
|---|---:|---|
| Grafana UI | `3000` | Validasi metrics UI |
| Prometheus UI | `9090` | Validasi metrics |

Portainer Agent tidak dibuka di `qa` sampai source CIDR Portainer Server central jelas.

## `prod`: no direct extra lab ports

Source file:

```text
terraform/envs/prod.tfvars
```

`prod` tidak punya extra direct lab ports:

```hcl
extra_ingress_rules = []
```

Artinya security group hanya memakai default inbound:

```text
22 SSH
80 HTTP
443 HTTPS
```

## Root volume per workspace

| Workspace | Root volume | Source file |
|---|---:|---|
| `dev` | `16` GiB | `terraform/envs/dev.tfvars` |
| `qa` | `16` GiB | `terraform/envs/qa.tfvars` |
| `prod` | `32` GiB | `terraform/envs/prod.tfvars` |

Semua root volume tetap memakai `gp3`, encrypted, dan `delete_on_termination=true`.

## Outbound tetap open untuk semua workspace

Outbound masih sama untuk `dev`, `qa`, dan `prod`:

```text
All protocols, all ports, destination 0.0.0.0/0
```

Outbound tetap open karena lab masih butuh download package, pull Docker image, akses AWS API, dan debug koneksi external.

## Kesimpulan

```text
dev  = Grafana, Prometheus, Portainer Agent terbuka untuk lab
qa   = Grafana dan Prometheus saja
prod = tidak ada extra direct lab ports
```

Arah berikutnya kalau ingin lebih aman:

1. SSH diganti dari `0.0.0.0/0` ke `IP_KAMU/32`.
2. Portainer Agent `9001` diganti dari `0.0.0.0/0` ke public IP local device atau management host `/32`.
3. Direct app ports hanya dibuka di environment yang benar-benar butuh akses UI.
