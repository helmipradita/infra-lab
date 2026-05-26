# Docker Service Ports and Terraform Test Cases

Panduan ini dipakai untuk eksperimen membuka inbound port Docker service lewat Terraform security group.

> Catatan keamanan: `dev` sengaja longgar untuk lab. Untuk pemakaian serius, ganti SSH/admin ports menjadi IP admin `/32`, VPN CIDR, atau security group source.

## Port service yang dipakai saat ini

| Service | Host port | Protocol | Fungsi | Saran exposure |
|---|---:|---|---|---|
| Grafana | `3000` | TCP | Metrics UI | Admin only `/32` |
| Prometheus | `9090` | TCP | Prometheus UI/API | Admin only `/32` atau internal |
| Portainer Agent | `9001` | TCP | Endpoint untuk Portainer Server central | Central Portainer IP `/32`; dev sementara boleh lab-open |

Portainer Server UI tidak dipasang di EC2 target. EC2 target hanya menjalankan Portainer Agent.

## Terraform config yang dipakai

Port tambahan disimpan di `extra_ingress_rules` pada file:

- `envs/dev.tfvars` -> Grafana, Prometheus, Portainer Agent
- `envs/qa.tfvars` -> Grafana dan Prometheus saja
- `envs/prod.tfvars` -> kosong, tidak ada extra direct lab ports

```mermaid
flowchart LR
    DEV["dev.tfvars\n3000, 9090, 9001"] --> DEVUSE["lab/debug"]
    QA["qa.tfvars\n3000, 9090"] --> QUSE["validasi observability"]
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

### Format dan validate

```bash
terraform fmt
terraform validate
```

Expected:

```text
Success! The configuration is valid.
```

### Plan dev

```bash
terraform workspace select dev
AWS_PROFILE=personal terraform plan -var-file=envs/dev.tfvars
```

Expected di output plan:

- Security group punya inbound bawaan `22`, `80`, `443`.
- Security group punya inbound tambahan:
  - `3000` Grafana UI
  - `9090` Prometheus UI
  - `9001` Portainer Agent

### Plan qa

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

### Plan prod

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
- `extra_ingress_rules = []`

## Test koneksi setelah apply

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
curl -I http://$EC2_IP:9090/targets
curl -I http://$EC2_IP:9001
```

Expected:

- Kalau container/service belum jalan: connection refused atau timeout.
- Kalau security group masih ketutup: timeout.
- Kalau security group terbuka dan service jalan: HTTP status seperti `200`, `204`, `302`, `401`, `404`, atau service-specific response.

## Test listener di EC2

SSH ke instance:

```bash
ssh -i ~/.ssh/your-aws-key-pair ubuntu@$EC2_IP
```

Cek listener:

```bash
sudo ss -tulpn
```

Cek container:

```bash
docker container ls
```

Expected container setelah Ansible deploy:

```text
portainer-agent
prometheus
grafana
node-exporter
cadvisor
```

## Catatan keamanan

Portainer Agent `9001` di `dev` boleh sementara `0.0.0.0/0` untuk lab karena Portainer Server central berjalan di device local dan public IP bisa berubah.

Untuk setup yang lebih aman, ganti ke:

```hcl
cidr_blocks = ["IP_KAMU/32"]
```
