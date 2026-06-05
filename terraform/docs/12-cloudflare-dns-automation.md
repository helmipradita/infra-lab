# 12 - Cloudflare DNS Automation

Dokumen ini menjadi referensi awal untuk otomasi DNS/subdomain `helmipradita.dev` lewat Cloudflare.

Konteks saat ini:

```text
Registrar domain : Porkbun
DNS manager      : Cloudflare
Domain           : helmipradita.dev
Infra server     : AWS EC2 dari Terraform
Bootstrap host   : Ansible
```

Karena nameserver/domain DNS dikelola Cloudflare, otomasi record subdomain dilakukan ke **Cloudflare API**, bukan ke Porkbun.

## Masalah yang ingin diselesaikan

Saat ini setiap kali membuat server baru atau IP server berubah, record DNS di Cloudflare diedit manual.

Contoh pekerjaan manual:

```text
1. terraform apply
2. lihat public IP EC2
3. buka Cloudflare dashboard
4. tambah atau update subdomain
5. isi A record ke public IP baru
6. ulangi untuk Grafana, Prometheus, Portainer Agent, atau service lain
```

Ini rawan lupa, lambat, dan tidak konsisten antar workspace.

Target otomasi:

```text
terraform apply
  -> buat/update EC2 atau EIP
  -> buat/update Cloudflare DNS records
  -> subdomain langsung resolve ke IP server yang benar
```

## Kesimpulan cepat

Bisa dilakukan dengan dua pendekatan:

| Pendekatan | Tool | Cocok untuk | Rekomendasi |
|---|---|---|---|
| Terraform Cloudflare Provider | Terraform | DNS sebagai bagian dari lifecycle infra | Utama |
| Ansible `community.general.cloudflare_dns` | Ansible | DNS dibuat saat playbook konfigurasi host jalan | Alternatif |

Untuk repo ini, pendekatan yang paling cocok adalah **Terraform Cloudflare Provider**.

Alasannya:

1. Terraform sudah membuat EC2 dan optional Elastic IP.
2. Terraform tahu IP final server dari resource/output.
3. DNS record termasuk infrastruktur, bukan konfigurasi software di dalam host.
4. Jika resource dihancurkan lewat `terraform destroy`, record DNS bisa ikut hilang dari state.
5. Perbedaan `dev`, `qa`, dan `prod` bisa diatur dari `terraform/envs/<env>.tfvars`.

## Diagram target

```mermaid
flowchart TB
    User["User"]
    TF["Terraform apply\nworkspace dev/qa/prod"]

    subgraph AWS["AWS"]
      EC2["EC2 instance"]
      EIP["Optional Elastic IP"]
    end

    subgraph CF["Cloudflare"]
      Zone["Zone helmipradita.dev"]
      DNS["DNS A records\ngrafana-dev, prometheus-dev, dll"]
    end

    ANS["Ansible playbook\nDocker / Monitoring / Portainer"]

    User --> TF
    TF --> EC2
    TF --> EIP
    EC2 --> TF
    EIP --> TF
    TF --> DNS
    Zone --> DNS
    User --> ANS
    ANS --> EC2
```

## Terraform Cloudflare Provider

Provider yang digunakan:

```hcl
terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }
}
```

Provider config idealnya tidak menaruh token langsung di file Terraform.

```hcl
provider "cloudflare" {}
```

Token dibaca dari environment variable:

```bash
export CLOUDFLARE_API_TOKEN="isi-token-cloudflare"
```

## Resource DNS record

Resource utama:

```hcl
resource "cloudflare_dns_record" "example" {
  zone_id = var.cloudflare_zone_id
  name    = "grafana-dev"
  type    = "A"
  content = aws_instance.basic_ec2[0].public_ip
  ttl     = 1
  proxied = false
}
```

Makna field:

| Field | Makna |
|---|---|
| `zone_id` | ID zone Cloudflare untuk `helmipradita.dev` |
| `name` | Nama record/subdomain, contoh `grafana-dev` |
| `type` | Tipe DNS record, biasanya `A` untuk IPv4 |
| `content` | Target record, contoh public IP EC2/EIP |
| `ttl` | TTL DNS; `1` berarti automatic di Cloudflare |
| `proxied` | `true` lewat proxy Cloudflare, `false` DNS-only |

Hasil contoh:

```text
grafana-dev.helmipradita.dev -> public IP EC2
```

## `proxied = false` vs `proxied = true`

Untuk lab saat ini, sebagian besar record sebaiknya **DNS-only**:

```hcl
proxied = false
```

Alasannya service lab memakai port non-standar:

| Service | Port | Rekomendasi proxy |
|---|---:|---|
| SSH | `22` | DNS-only |
| Grafana | `3000` | DNS-only, kecuali nanti lewat reverse proxy HTTPS |
| Prometheus | `9090` | DNS-only, kecuali nanti lewat reverse proxy HTTPS |
| Portainer Agent | `9001` | DNS-only |
| Website HTTP | `80` | Bisa proxied |
| Website HTTPS | `443` | Bisa proxied |

Cloudflare proxy standar cocok untuk HTTP/HTTPS. Untuk direct service ports seperti `3000`, `9090`, dan `9001`, gunakan `proxied = false` kecuali nanti arsitektur berubah memakai reverse proxy di port `443`.

## Desain variable-driven yang disarankan

Tambahkan variable untuk mengaktifkan atau mematikan DNS automation:

```hcl
variable "enable_cloudflare_dns" {
  type    = bool
  default = false
}
```

Tambahkan zone ID:

```hcl
variable "cloudflare_zone_id" {
  type      = string
  default   = null
  sensitive = true
}
```

Tambahkan daftar DNS records:

```hcl
variable "cloudflare_dns_records" {
  type = list(object({
    name           = string
    type           = string
    instance_index = number
    proxied        = bool
  }))
  default = []
}
```

Contoh resource:

```hcl
resource "cloudflare_dns_record" "records" {
  for_each = var.enable_cloudflare_dns ? {
    for record in var.cloudflare_dns_records : record.name => record
  } : {}

  zone_id = var.cloudflare_zone_id
  name    = each.value.name
  type    = each.value.type
  content = var.enable_eip ? aws_eip.basic_ec2[each.value.instance_index].public_ip : aws_instance.basic_ec2[each.value.instance_index].public_ip
  ttl     = 1
  proxied = each.value.proxied
}
```

Catatan desain:

- `instance_index` mengikuti index `aws_instance.basic_ec2[count]`.
- Jika `enable_eip = true`, record mengarah ke EIP.
- Jika `enable_eip = false`, record mengarah ke public IP EC2 biasa.
- Untuk record yang butuh target custom seperti CNAME, desain variable perlu diperluas.

## Contoh tfvars per workspace

### `dev`

```hcl
enable_cloudflare_dns = true
cloudflare_zone_id    = "isi-zone-id-cloudflare"

cloudflare_dns_records = [
  {
    name           = "grafana-dev"
    type           = "A"
    instance_index = 0
    proxied        = false
  },
  {
    name           = "prometheus-dev"
    type           = "A"
    instance_index = 0
    proxied        = false
  },
  {
    name           = "portainer-agent-dev"
    type           = "A"
    instance_index = 0
    proxied        = false
  }
]
```

### `qa`

```hcl
enable_cloudflare_dns = true
cloudflare_zone_id    = "isi-zone-id-cloudflare"

cloudflare_dns_records = [
  {
    name           = "grafana-qa-0"
    type           = "A"
    instance_index = 0
    proxied        = false
  },
  {
    name           = "grafana-qa-1"
    type           = "A"
    instance_index = 1
    proxied        = false
  }
]
```

### `prod`

```hcl
enable_cloudflare_dns = true
cloudflare_zone_id    = "isi-zone-id-cloudflare"

cloudflare_dns_records = [
  {
    name           = "app-prod-0"
    type           = "A"
    instance_index = 0
    proxied        = true
  }
]
```

Untuk `prod`, `proxied = true` hanya aman jika service berjalan lewat HTTP/HTTPS di port yang didukung Cloudflare, biasanya `80`/`443`.

## Ansible sebagai alternatif

Ansible bisa memakai module:

```yaml
community.general.cloudflare_dns
```

Contoh:

```yaml
- name: Add A record for Grafana dev
  community.general.cloudflare_dns:
    zone: helmipradita.dev
    record: grafana-dev
    type: A
    value: "{{ public_ip }}"
    proxied: false
    api_token: "{{ cloudflare_api_token }}"
```

Kapan Ansible lebih cocok:

1. DNS dibuat setelah aplikasi benar-benar berhasil dideploy.
2. DNS tergantung hasil runtime dari playbook.
3. Terraform tidak mengelola server/IP tersebut.

Untuk repo ini, Ansible kurang ideal sebagai sumber utama DNS karena IP server berasal dari Terraform.

## Credential dan security

Jangan commit token Cloudflare.

Jangan taruh ini di file repo:

```hcl
cloudflare_api_token = "..."
```

Gunakan environment variable:

```bash
export CLOUDFLARE_API_TOKEN="..."
```

Permission Cloudflare API Token yang disarankan:

```text
Zone - DNS - Edit
Zone - Zone - Read
Scope: hanya zone helmipradita.dev
```

Data yang boleh masuk tfvars:

```hcl
cloudflare_zone_id = "..."
```

Zone ID bukan secret sekuat API token, tapi tetap bisa diperlakukan sensitif kalau ingin lebih rapi.

## PRD implementasi singkat

### Tujuan

Mengotomasi pembuatan dan update DNS records Cloudflare untuk `helmipradita.dev` dari Terraform, sehingga subdomain lab mengarah otomatis ke public IP/EIP AWS EC2 sesuai workspace.

### Non-goals

Tidak termasuk:

1. Memindahkan registrar dari Porkbun.
2. Mengubah nameserver Cloudflare.
3. Membuat Cloudflare Tunnel.
4. Membuat reverse proxy HTTPS.
5. Membuat SSL origin certificate.
6. Mengubah Ansible inventory otomatis.
7. Deploy aplikasi baru.

### User story

Sebagai pemilik infra lab, saya ingin menjalankan:

```bash
terraform workspace select dev
AWS_PROFILE=personal terraform apply -var-file=envs/dev.tfvars
```

Lalu DNS records seperti ini otomatis dibuat/update:

```text
grafana-dev.helmipradita.dev
prometheus-dev.helmipradita.dev
portainer-agent-dev.helmipradita.dev
```

Dan semuanya mengarah ke IP EC2 workspace `dev`.

### Acceptance criteria

Implementasi dianggap selesai jika:

1. Terraform punya Cloudflare provider configuration.
2. DNS automation bisa dimatikan dengan `enable_cloudflare_dns = false`.
3. DNS records bisa didefinisikan dari `terraform/envs/<env>.tfvars`.
4. Record A bisa mengarah ke public IP EC2 jika `enable_eip = false`.
5. Record A bisa mengarah ke EIP jika `enable_eip = true`.
6. `terraform fmt` sukses.
7. `terraform validate` sukses.
8. `terraform plan` menunjukkan resource `cloudflare_dns_record` yang sesuai saat DNS diaktifkan.
9. Cloudflare API token tidak masuk git.

### File yang kemungkinan diubah

```text
terraform/versions.tf       # tambah required provider cloudflare
terraform/providers.tf      # tambah provider cloudflare jika file ini ada/ingin dipisah
terraform/variables.tf      # tambah variable enable_cloudflare_dns, cloudflare_zone_id, cloudflare_dns_records
terraform/main.tf           # tambah resource cloudflare_dns_record atau pisah ke dns.tf
terraform/envs/dev.tfvars   # tambah config DNS dev
terraform/envs/qa.tfvars    # tambah config DNS qa jika perlu
terraform/envs/prod.tfvars  # tambah config DNS prod jika perlu
terraform/outputs.tf        # optional output FQDN records
```

Jika ingin file lebih rapi, buat file baru:

```text
terraform/dns.tf
```

### Rencana implementasi

1. Cek struktur file Terraform saat ini.
2. Tambah required provider `cloudflare/cloudflare`.
3. Tambah provider block `provider "cloudflare" {}`.
4. Tambah variables DNS automation.
5. Tambah resource `cloudflare_dns_record` dengan `for_each`.
6. Tambah contoh DNS records di `dev.tfvars`.
7. Jalankan `terraform fmt`.
8. Jalankan `terraform validate`.
9. Jalankan `terraform plan` setelah user menyediakan `CLOUDFLARE_API_TOKEN` dan `cloudflare_zone_id`.
10. Review plan sebelum apply.

### Pertanyaan yang perlu dijawab sebelum implementasi

1. Subdomain apa saja yang ingin dibuat per workspace?
2. Untuk `prod`, record mau proxied atau DNS-only?
3. Apakah semua record A diarahkan ke instance index tertentu, atau perlu pattern otomatis per instance?
4. Apakah `cloudflare_zone_id` boleh disimpan di tfvars, atau mau lewat env/secret variable?
5. Apakah ingin DNS record dihancurkan saat `terraform destroy`, atau ada record yang harus tetap dipertahankan?

## Referensi dokumentasi

Context7 reference yang dipakai saat menyusun dokumen ini:

```text
/cloudflare/terraform-provider-cloudflare
/ansible-collections/community.general
```

Poin dokumentasi yang relevan:

1. Cloudflare Terraform Provider menyediakan resource `cloudflare_dns_record`.
2. `cloudflare_dns_record` mendukung field `zone_id`, `name`, `type`, `content`, `ttl`, dan `proxied`.
3. `ttl = 1` berarti automatic TTL di Cloudflare.
4. Ansible `community.general.cloudflare_dns` bisa membuat, update, dan delete DNS records Cloudflare dengan `api_token`.
