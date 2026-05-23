# 11 - Workspace Network Posture

Dokumen ini menggambarkan pembeda network posture untuk workspace `dev`, `qa`, dan `prod`.

Intinya:

```text
workspace beda = posture security beda
```

Bukan cuma beda jumlah instance.

## Mental model

Bayangin tiap workspace seperti rumah dengan level akses berbeda.

```mermaid
flowchart LR
    Internet["Internet\n0.0.0.0/0"]

    subgraph DEV["dev\nrumah lab / bengkel"]
      DevDoor["Banyak pintu dibuka\nuntuk eksperimen"]
    end

    subgraph QA["qa\nruang uji"]
      QaDoor["Beberapa pintu penting\ndibuka untuk validasi"]
    end

    subgraph PROD["prod\nrumah utama"]
      ProdDoor["Hanya pintu utama\nyang public"]
    end

    Internet --> DevDoor
    Internet --> QaDoor
    Internet --> ProdDoor
```

## Ringkasan posture saat ini

| Workspace | Default inbound | Extra inbound | Outbound | Makna |
|---|---|---|---|---|
| `dev` | SSH, HTTP, HTTPS | Banyak lab ports | Open | Eksperimen bebas |
| `qa` | SSH, HTTP, HTTPS | Grafana, Prometheus, Portainer HTTPS | Open | Validasi observability/admin UI |
| `prod` | SSH, HTTP, HTTPS | Tidak ada | Open | Public surface paling kecil |

Default inbound berasal dari `variables.tf`:

```text
22   SSH
80   HTTP
443  HTTPS
```

Saat ini SSH masih memakai default open:

```text
0.0.0.0/0
```

Nanti kalau sudah punya IP admin tetap, `qa` dan `prod` bisa dibuat lebih aman dengan:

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
      DevObs["Observability\n3000, 9090, 9080, 3100, 9100"]
      DevTrace["Telemetry/tracing\n12345, 4317, 4318, 3200, 9095"]
      DevData["Database/admin lab\n5432, 3306, 6379, 5540, 5050"]
      DevPortainer["Portainer\n9443, 9000"]
    end

    subgraph QaExtra["qa extra_ingress_rules"]
      QaGrafana["3000 Grafana"]
      QaPrometheus["9090 Prometheus"]
      QaPortainer["9443 Portainer HTTPS"]
    end

    subgraph ProdExtra["prod extra_ingress_rules"]
      ProdNone["kosong\n[]"]
    end

    Internet --> SSH
    Internet --> HTTP
    Internet --> HTTPS

    Internet --> DevObs
    Internet --> DevTrace
    Internet --> DevData
    Internet --> DevPortainer

    Internet --> QaGrafana
    Internet --> QaPrometheus
    Internet --> QaPortainer

    Internet -.-> ProdNone
```

## `dev`: inbound longgar

Source file:

```text
terraform/envs/dev.tfvars
```

`dev` dipakai sebagai lab. Karena itu `extra_ingress_rules` masih membuka banyak port service langsung.

Port tambahan `dev`:

| Service | Port | Fungsi |
|---|---:|---|
| Grafana UI | `3000` | Dashboard UI |
| Prometheus UI | `9090` | Metrics UI/API |
| Promtail metrics | `9080` | Debug/status Promtail |
| Loki API | `3100` | Log API |
| Node Exporter metrics | `9100` | Host metrics |
| Grafana Alloy UI | `12345` | Alloy debug UI |
| OTLP gRPC | `4317` | Telemetry receiver |
| OTLP HTTP | `4318` | Telemetry receiver |
| Tempo HTTP | `3200` | Trace API |
| Tempo gRPC | `9095` | Tempo internal gRPC |
| PostgreSQL | `5432` | Database lab |
| MySQL | `3306` | Database lab |
| Redis | `6379` | Cache lab |
| Redis Insight | `5540` | Redis admin UI |
| pgAdmin | `5050` | PostgreSQL admin UI |
| Portainer HTTPS | `9443` | Docker management UI |
| Portainer HTTP legacy | `9000` | Portainer legacy UI |

Mental model:

```text
dev = banyak pintu dibuka supaya gampang coba-coba dan debug
```

## `qa`: hanya port validasi penting

Source file:

```text
terraform/envs/qa.tfvars
```

`qa` dibuat lebih ketat dari `dev`. Database, Redis, Loki, Tempo, OTLP, dan exporter tidak dibuka langsung.

Port tambahan `qa`:

| Service | Port | Fungsi |
|---|---:|---|
| Grafana UI | `3000` | Validasi dashboard |
| Prometheus UI | `9090` | Validasi metrics |
| Portainer HTTPS | `9443` | Validasi Docker management UI |

Mental model:

```text
qa = cukup buka pintu yang dibutuhkan untuk uji dan observability
```

## `prod`: no direct extra lab ports

Source file:

```text
terraform/envs/prod.tfvars
```

`prod` sekarang tidak punya extra direct lab ports:

```hcl
extra_ingress_rules = []
```

Artinya security group hanya memakai default inbound:

```text
22 SSH
80 HTTP
443 HTTPS
```

Mental model:

```text
prod = jangan expose port mentah; arahkan akses app lewat HTTP/HTTPS/reverse proxy
```

## Outbound tetap open untuk semua workspace

Outbound masih sama untuk `dev`, `qa`, dan `prod`:

```text
All protocols, all ports, destination 0.0.0.0/0
```

Diagram:

```mermaid
flowchart LR
    subgraph AWS["EC2 per workspace"]
      DevEC2["dev EC2"]
      QaEC2["qa EC2"]
      ProdEC2["prod EC2"]
    end

    Internet["Internet / external services\n0.0.0.0/0"]
    Apt["apt update"]
    Docker["docker pull"]
    AwsApi["AWS API"]
    External["curl / package download"]

    DevEC2 --> Internet
    QaEC2 --> Internet
    ProdEC2 --> Internet

    Internet --> Apt
    Internet --> Docker
    Internet --> AwsApi
    Internet --> External
```

Kenapa outbound belum dibedakan?

```text
Karena lab masih butuh download package, pull Docker image, akses AWS API, dan debug koneksi external.
```

Kalau outbound terlalu cepat diketatkan, error lab jadi susah dibaca:

```text
apakah app rusak?
apakah Docker image gagal pull?
apakah DNS keluar diblok?
apakah security group outbound salah?
```

Jadi pembeda saat ini fokus ke inbound dulu.

## Flow Terraform membaca posture ini

```mermaid
sequenceDiagram
    participant User
    participant WS as Terraform workspace
    participant Vars as envs/<env>.tfvars
    participant Main as main.tf
    participant SG as aws_security_group.web_ssh

    User->>WS: terraform workspace select dev/qa/prod
    User->>Vars: terraform plan -var-file=envs/<env>.tfvars
    Vars->>Main: kirim environment, instance_count, enable_eip, extra_ingress_rules
    Main->>SG: buat default inbound 22/80/443
    Main->>SG: render dynamic extra_ingress_rules sesuai env
    Main->>SG: buat outbound open 0.0.0.0/0
```

## Kesimpulan

```text
dev  = longgar, semua lab ports terbuka
qa   = sedang, hanya Grafana + Prometheus + Portainer HTTPS
prod = ketat, tidak ada extra direct lab ports
```

Arah berikutnya kalau ingin lebih aman:

1. `qa` dan `prod` SSH diganti dari `0.0.0.0/0` ke `IP_KAMU/32`.
2. App UI diakses lewat Traefik HTTP/HTTPS, bukan direct port.
3. Database/cache/metrics internal tidak dibuka public.
