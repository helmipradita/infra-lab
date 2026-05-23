# Docker Service Ports and Terraform Test Cases

Panduan ini dipakai untuk eksperimen membuka inbound port Docker service lewat Terraform security group.

> Catatan keamanan: posture sekarang sengaja dibedakan per workspace. `dev` longgar untuk lab, `qa` hanya membuka beberapa UI validasi, dan `prod` tidak membuka extra direct lab ports. Untuk pemakaian serius, ganti SSH/admin ports menjadi IP admin `/32`, VPN CIDR, atau security group source.

## Port default service

| Service | Default host port | Protocol | Fungsi | Saran exposure |
|---|---:|---|---|---|
| Grafana | `3000` | TCP | Dashboard UI | Admin only `/32` |
| Prometheus | `9090` | TCP | Prometheus UI/API | Admin only `/32` atau internal |
| Promtail | `9080` | TCP | Metrics/status Promtail | Internal |
| Loki | `3100` | TCP | Loki API | Internal |
| Node Exporter | `9100` | TCP | Host metrics scrape target | Internal |
| Grafana Alloy UI | `12345` | TCP | Alloy UI/debug | Admin only `/32` atau internal |
| OTLP gRPC | `4317` | TCP | OpenTelemetry gRPC receiver | Internal |
| OTLP HTTP | `4318` | TCP | OpenTelemetry HTTP receiver | Internal |
| Tempo HTTP | `3200` | TCP | Tempo HTTP endpoint | Internal |
| Tempo gRPC | `9095` | TCP | Tempo internal gRPC | Internal |
| PostgreSQL | `5432` | TCP | Database | Jangan public |
| MySQL | `3306` | TCP | Database | Jangan public |
| Redis | `6379` | TCP | Cache/database | Jangan public |
| Redis Insight | `5540` | TCP | Redis Insight UI | Admin only `/32` |
| pgAdmin | `5050` | TCP | pgAdmin host port umum | Admin only `/32` |
| Portainer HTTPS | `9443` | TCP | Portainer UI HTTPS | Admin only `/32` |
| Portainer HTTP legacy | `9000` | TCP | Portainer UI lama | Hindari public |

## Terraform config yang dipakai

Port tambahan disimpan di `extra_ingress_rules` pada file:

- `envs/dev.tfvars` -> banyak lab ports untuk eksperimen
- `envs/qa.tfvars` -> hanya Grafana, Prometheus, dan Portainer HTTPS
- `envs/prod.tfvars` -> kosong, tidak ada extra direct lab ports

```mermaid
flowchart LR
    DEV["dev.tfvars\nextra lengkap"] --> DEVUSE["lab/debug"]
    QA["qa.tfvars\n3000, 9090, 9443"] --> QUSE["validasi UI penting"]
    PROD["prod.tfvars\n[]"] --> PUSE["surface kecil"]
```

Masing-masing rule punya bentuk:

```hcl
{
  description = "Grafana UI"
  from_port   = 3000
  to_port     = 3000
  protocol    = "tcp"
  cidr_blocks = ["0.0.0.0/0"]
}
```

Kalau mau admin-only, ganti `cidr_blocks` menjadi IP publik kamu:

```hcl
cidr_blocks = ["203.0.113.10/32"]
```

Cek IP publik lokal:

```bash
curl -4 ifconfig.me
```

## Test Terraform per environment

Jalankan dari folder `terraform/`.

### 1. Format dan validate

```bash
terraform fmt
terraform validate
```

Expected:

```text
Success! The configuration is valid.
```

### 2. Plan dev

```bash
terraform workspace select dev
AWS_PROFILE=personal terraform plan -var-file=envs/dev.tfvars
```

Expected di output plan:

- Security group punya inbound bawaan `22`, `80`, `443`.
- Security group punya inbound tambahan:
  - `3000`
  - `9090`
  - `9080`
  - `3100`
  - `9100`
  - `12345`
  - `4317`
  - `4318`
  - `3200`
  - `9095`
  - `5432`
  - `3306`
  - `6379`
  - `5540`
  - `5050`
  - `9443`
  - `9000`

### 3. Plan qa

```bash
terraform workspace select qa
AWS_PROFILE=personal terraform plan -var-file=envs/qa.tfvars
```

Expected untuk `qa`:

- `environment = "qa"`
- `instance_count = 2`
- `enable_eip = false`
- default inbound tetap `22`, `80`, `443`
- extra inbound hanya:
  - `3000` Grafana UI
  - `9090` Prometheus UI
  - `9443` Portainer HTTPS

### 4. Plan prod

```bash
terraform workspace select prod
AWS_PROFILE=personal terraform plan -var-file=envs/prod.tfvars
```

Expected untuk `prod`:

- `environment = "prod"`
- `instance_count = 3`
- `enable_eip = true`
- Ada resource EIP dan EIP association.
- default inbound tetap `22`, `80`, `443`
- `extra_ingress_rules = []`, jadi tidak ada direct lab ports seperti Grafana, Prometheus, database, Redis, atau Portainer.

## Test koneksi setelah apply

Pilih test sesuai workspace. Jangan harapkan semua port `dev` reachable di `qa` atau `prod`, karena memang sudah dibedakan.

```mermaid
flowchart TB
    Test["Test port"]
    Test --> Dev["dev\ncek semua lab ports"]
    Test --> QA["qa\ncek 3000, 9090, 9443"]
    Test --> Prod["prod\ncek 80/443 atau app via reverse proxy"]

    Dev --> DevFail["Port database/cache bisa reachable\njika service listen"]
    QA --> QaFail["DB/Redis/OTLP harus timeout\nkarena tidak dibuka SG"]
    Prod --> ProdFail["Extra lab ports harus timeout\nkarena extra_ingress_rules kosong"]
```


Ambil public IP dari output Terraform:

```bash
terraform output public_ips
```

Set variabel shell:

```bash
export EC2_IP="x.x.x.x"
```

### UI/API HTTP-like

```bash
curl -I http://$EC2_IP:3000
curl -I http://$EC2_IP:9090
curl -I http://$EC2_IP:9080
curl -I http://$EC2_IP:3100/ready
curl -I http://$EC2_IP:9100/metrics
curl -I http://$EC2_IP:12345
curl -I http://$EC2_IP:3200/ready
curl -I http://$EC2_IP:5540
curl -I http://$EC2_IP:5050
curl -k -I https://$EC2_IP:9443
curl -I http://$EC2_IP:9000
```

Expected:

- Kalau container/service belum jalan: connection refused atau timeout.
- Kalau security group masih ketutup: timeout.
- Kalau security group terbuka dan service jalan: HTTP status seperti `200`, `302`, `401`, `404`, atau service-specific response.

### TCP database/cache

```bash
nc -vz $EC2_IP 5432
nc -vz $EC2_IP 3306
nc -vz $EC2_IP 6379
nc -vz $EC2_IP 4317
nc -vz $EC2_IP 4318
nc -vz $EC2_IP 9095
```

Expected:

- `succeeded` berarti port reachable dan ada listener.
- `connection refused` berarti inbound sampai ke instance tapi service belum listen.
- `timed out` biasanya security group/NACL/routing/firewall OS belum mengizinkan.

## Test listener di EC2

SSH ke instance:

```bash
ssh -i /path/to/key.pem ubuntu@$EC2_IP
```

Cek port yang listen:

```bash
sudo ss -tulpn
```

Cek Docker port publish:

```bash
docker ps --format 'table {{.Names}}\t{{.Ports}}'
```

## Saran mode aman setelah eksperimen

Untuk `prod`, sebaiknya expose public hanya:

- `80`
- `443`

Lalu ubah port ini menjadi admin-only `/32` atau internal:

- `22`
- `3000`
- `9090`
- `5540`
- `5050`
- `9443`
- `9000`

Dan jangan buka public:

- `9080`
- `3100`
- `9100`
- `12345`
- `4317`
- `4318`
- `3200`
- `9095`
- `5432`
- `3306`
- `6379`
