# Inbound, Outbound, dan CIDR

## 1. Bedanya inbound dan outbound

Bayangin EC2/server kamu seperti rumah.

### Inbound

**Traffic yang masuk ke server kamu.**

Contoh:

```text
Laptop kamu ---> EC2
```

Misalnya kamu akses:

```text
http://EC2_PUBLIC_IP:3000
ssh ubuntu@EC2_PUBLIC_IP
```

Berarti kamu sedang masuk ke EC2.

Contoh inbound rule:

| Port | Artinya |
|---:|---|
| `22` | orang boleh SSH ke server |
| `80` | orang boleh akses HTTP |
| `443` | orang boleh akses HTTPS |
| `3000` | orang boleh akses Grafana |
| `5432` | orang boleh akses PostgreSQL |

Kalau inbound port tidak dibuka, orang luar tidak bisa connect ke port itu.

### Outbound

**Traffic yang keluar dari server kamu.**

Contoh:

```text
EC2 ---> Internet
```

Misalnya EC2 kamu menjalankan:

```bash
sudo apt update
docker pull grafana/grafana
curl https://google.com
```

Berarti EC2 sedang keluar ke internet.

Contoh outbound rule:

| Port tujuan | Artinya |
|---:|---|
| `80` | EC2 boleh akses HTTP keluar |
| `443` | EC2 boleh akses HTTPS keluar |
| `53` | EC2 boleh DNS lookup |
| `0-65535` | EC2 boleh akses semua port keluar |

Di Terraform kamu sekarang outbound-nya:

```hcl
egress {
  from_port   = 0
  to_port     = 0
  protocol    = "-1"
  cidr_blocks = ["0.0.0.0/0"]
}
```

Artinya:

```text
EC2 boleh keluar ke mana saja, pakai protocol/port apa saja.
```

Ini umum untuk lab/dev karena EC2 perlu download package, pull Docker image, connect ke AWS API, dan lain-lain.

## Ringkasnya

| Arah | Meaning | Contoh |
|---|---|---|
| Inbound | Dari luar masuk ke EC2 | laptop kamu buka Grafana di EC2 port `3000` |
| Outbound | Dari EC2 keluar ke luar | EC2 `docker pull`, `apt update`, `curl` |

## 2. Bedanya CIDR `0.0.0.0/0`, `0.0.0.0/32`, `0.0.0.0/24`, dll

CIDR itu format untuk menentukan **range IP**.

Formatnya:

```text
IP/prefix
```

Contoh:

```text
192.168.1.0/24
```

Artinya IP dari:

```text
192.168.1.0 sampai 192.168.1.255
```

Prefix `/24`, `/32`, `/16`, `/0` menentukan seberapa luas range-nya.

## `0.0.0.0/0`

Ini artinya:

```text
Semua IPv4 address di dunia
```

Range-nya:

```text
0.0.0.0 sampai 255.255.255.255
```

Kalau inbound rule:

```hcl
cidr_blocks = ["0.0.0.0/0"]
```

Artinya:

```text
siapa pun dari internet boleh mencoba connect ke port itu
```

Contoh:

```hcl
from_port   = 22
to_port     = 22
cidr_blocks = ["0.0.0.0/0"]
```

Artinya SSH terbuka dari seluruh internet.

Untuk lab boleh, tapi untuk prod bahaya.

## `0.0.0.0/32`

Ini beda jauh.

`/32` artinya **1 IP saja**.

Jadi:

```text
0.0.0.0/32
```

artinya hanya IP:

```text
0.0.0.0
```

Bukan semua IP.

Tapi `0.0.0.0` bukan IP publik normal untuk client. Jadi untuk inbound security group, ini biasanya **tidak berguna**.

Kalau kamu pakai:

```hcl
cidr_blocks = ["0.0.0.0/32"]
```

maka hasilnya kira-kira:

```text
hanya IP 0.0.0.0 yang boleh masuk
```

Praktisnya: hampir tidak ada yang bisa akses.

## `0.0.0.0/24`

`/24` artinya 256 IP dalam satu network.

Jadi:

```text
0.0.0.0/24
```

range-nya:

```text
0.0.0.0 sampai 0.0.0.255
```

Ini juga hampir tidak berguna untuk allow user internet normal, karena IP publik user kamu bukan di range itu.

## Contoh CIDR yang benar untuk admin-only

Misal IP publik rumah/kantor kamu:

```text
36.72.10.55
```

Maka pakai:

```hcl
cidr_blocks = ["36.72.10.55/32"]
```

Artinya:

```text
hanya IP 36.72.10.55 yang boleh masuk
```

Ini yang dimaksud **Admin only `/32`**.

## Contoh CIDR umum

| CIDR | Jumlah IP | Artinya |
|---|---:|---|
| `0.0.0.0/0` | semua IPv4 | semua orang di internet |
| `36.72.10.55/32` | 1 IP | hanya IP itu |
| `36.72.10.0/24` | 256 IP | IP `36.72.10.0` sampai `36.72.10.255` |
| `36.72.0.0/16` | 65.536 IP | IP `36.72.0.0` sampai `36.72.255.255` |
| `10.0.0.0/8` | private network besar | internal VPC/private network |
| `172.16.0.0/12` | private network | internal network |
| `192.168.0.0/16` | private network | LAN/private network |

## Analogi gampang

CIDR itu seperti menentukan siapa yang boleh masuk rumah.

### `0.0.0.0/0`

```text
Semua orang boleh masuk pagar
```

### `36.72.10.55/32`

```text
Cuma 1 orang dengan KTP/IP tertentu yang boleh masuk
```

### `36.72.10.0/24`

```text
Semua orang dari satu kompleks/blok tertentu boleh masuk
```

### `36.72.0.0/16`

```text
Semua orang dari satu kota/area besar boleh masuk
```

## Saran untuk Terraform kamu

Untuk eksperimen:

```hcl
cidr_blocks = ["0.0.0.0/0"]
```

boleh.

Untuk lebih aman:

```hcl
cidr_blocks = ["IP_KAMU/32"]
```

Contoh:

```hcl
cidr_blocks = ["36.72.10.55/32"]
```

Untuk port sensitif seperti ini sebaiknya jangan `0.0.0.0/0`:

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
```

Minimal pakai IP kamu `/32`.

## Posture per workspace sekarang

Project ini sekarang membedakan inbound per workspace:

```mermaid
flowchart TB
    subgraph DEV["dev"]
      DevAll["Extra: semua lab ports\n3000, 9090, 9080, 3100, 9100\n12345, 4317, 4318, 3200, 9095\n5432, 3306, 6379, 5540, 5050\n9443, 9000"]
    end

    subgraph QA["qa"]
      QaOnly["Extra: hanya\n3000 Grafana\n9090 Prometheus\n9443 Portainer HTTPS"]
    end

    subgraph PROD["prod"]
      ProdNone["Extra: kosong []"]
    end
```

```text
dev  = longgar, semua lab ports terbuka
qa   = sedang, hanya observability/admin UI penting
prod = ketat, tidak ada extra direct lab ports
```

Detail lengkap lihat:
- [terraform/docs/11-workspace-network-posture.md](terraform/docs/11-workspace-network-posture.md)
