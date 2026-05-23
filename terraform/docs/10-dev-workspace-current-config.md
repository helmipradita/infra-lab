# Terraform Workspace Dev Current Config

Dokumen ini merangkum kondisi konfigurasi Terraform untuk workspace `dev`.

## Status state lokal

Workspace aktif saat dicek:

```text
dev
```

State Terraform lokal kosong:

```text
terraform state list
# no output

terraform output -json
# {}
```

Artinya: dari sisi Terraform state lokal, **belum ada resource dev yang tercatat sedang ter-manage/ter-apply** di workspace ini.

Kemungkinan penyebab:

- Belum pernah `terraform apply` di workspace `dev`.
- State remote belum dikonfigurasi/diambil.
- Resource pernah dibuat lalu sudah dihancurkan.

Jadi isi dokumen ini adalah **kondisi konfigurasi yang akan dibuat**, bukan bukti bahwa resource dev sudah ada di AWS sekarang.

## Config dev yang akan dipakai kalau `plan/apply`

Sumber utama:

```text
terraform/envs/dev.tfvars
```

## Environment

```text
environment = dev
region      = us-east-1
```

## Instance

```text
instance_count = 1
instance_type  = c7i-flex.large
ami_id         = ami-091138d0f0d41ff90
key_name       = your-aws-key-pair
```

Untuk `c7i-flex.large`, spesifikasi umumnya:

```text
vCPU   = 2
memory = 4 GiB
```

## Disk/root volume

```text
root_volume_size = 16 GiB
root_volume_type = gp3
```

## Public IP / Elastic IP

```text
associate_public_ip_address = true
enable_eip                  = false
```

Artinya:

- EC2 akan punya **public IP biasa/ephemeral**.
- Tidak membuat Elastic IP.
- Kalau instance stop/start, public IP biasa bisa berubah.

## Security Group

Nama security group:

```text
basic-ec2-web-ssh-dev
```

Security group di-attach ke instance lewat:

```text
aws_security_group.web_ssh
```

Deskripsi security group:

```text
Allow SSH, HTTP, and HTTPS access
```

## Inbound rules dev

Semua inbound saat ini memakai:

```text
0.0.0.0/0
```

Artinya terbuka dari semua IPv4 internet.

### Default inbound

| Service | Port | Protocol | CIDR |
|---|---:|---|---|
| SSH | `22` | TCP | `0.0.0.0/0` |
| HTTP | `80` | TCP | `0.0.0.0/0` |
| HTTPS | `443` | TCP | `0.0.0.0/0` |

### Extra Docker/service inbound

| Service | Port | Protocol | CIDR |
|---|---:|---|---|
| Grafana UI | `3000` | TCP | `0.0.0.0/0` |
| Prometheus UI | `9090` | TCP | `0.0.0.0/0` |
| Promtail metrics | `9080` | TCP | `0.0.0.0/0` |
| Loki API | `3100` | TCP | `0.0.0.0/0` |
| Node Exporter metrics | `9100` | TCP | `0.0.0.0/0` |
| Grafana Alloy UI | `12345` | TCP | `0.0.0.0/0` |
| OTLP gRPC | `4317` | TCP | `0.0.0.0/0` |
| OTLP HTTP | `4318` | TCP | `0.0.0.0/0` |
| Tempo HTTP | `3200` | TCP | `0.0.0.0/0` |
| Tempo gRPC | `9095` | TCP | `0.0.0.0/0` |
| PostgreSQL | `5432` | TCP | `0.0.0.0/0` |
| MySQL | `3306` | TCP | `0.0.0.0/0` |
| Redis | `6379` | TCP | `0.0.0.0/0` |
| Redis Insight | `5540` | TCP | `0.0.0.0/0` |
| pgAdmin | `5050` | TCP | `0.0.0.0/0` |
| Portainer HTTPS | `9443` | TCP | `0.0.0.0/0` |
| Portainer HTTP legacy | `9000` | TCP | `0.0.0.0/0` |

## Outbound rules dev

Outbound:

```text
All traffic allowed
```

Detail:

| Direction | Protocol | Port | CIDR |
|---|---|---|---|
| Outbound | All protocols | All ports | `0.0.0.0/0` |

Artinya EC2 bisa keluar ke internet untuk:

- `apt update`
- install package
- `docker pull`
- akses AWS API
- akses HTTP/HTTPS external
- DNS, telemetry, dan lain-lain

## Kesimpulan dev saat ini

Kalau nanti kamu start/apply workspace `dev`, target config-nya:

```text
1x EC2 c7i-flex.large
2 vCPU
4 GiB RAM
16 GiB gp3 disk
Ubuntu AMI ami-091138d0f0d41ff90
Public IP enabled
No Elastic IP
SG: basic-ec2-web-ssh-dev
Inbound: SSH, HTTP, HTTPS + semua port Docker observability/database terbuka ke 0.0.0.0/0
Outbound: all traffic ke 0.0.0.0/0
```

## Catatan keamanan

Konfigurasi `dev` saat ini memang dibuat longgar untuk eksperimen.

Untuk pemakaian yang lebih aman, ubah port sensitif dari:

```hcl
cidr_blocks = ["0.0.0.0/0"]
```

menjadi IP admin:

```hcl
cidr_blocks = ["IP_KAMU/32"]
```

Port yang sebaiknya tidak public:

```text
22 SSH
5432 PostgreSQL
3306 MySQL
6379 Redis
9443 Portainer
5050 pgAdmin
5540 Redis Insight
9090 Prometheus
3000 Grafana
3100 Loki
9100 Node Exporter
9080 Promtail
4317 OTLP gRPC
4318 OTLP HTTP
3200 Tempo HTTP
9095 Tempo gRPC
```
