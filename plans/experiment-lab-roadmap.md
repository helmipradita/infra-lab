# Experiment Lab Roadmap

Roadmap ide eksperimen setelah lab sudah bisa:

- create/destroy EC2 AWS via Terraform
- bootstrap server via Ansible
- install Docker
- install Docker Compose
- install NVM + Node.js LTS

## 1. Deploy aplikasi Docker Compose sederhana

Tujuan: membuktikan flow full dari infrastructure provisioning sampai aplikasi jalan.

Target awal yang menarik:

### Portainer

Portainer cocok untuk belajar Docker management UI.

Yang bisa dipelajari:
- deploy container via Docker Compose
- expose UI ke port tertentu
- manage container, image, volume, network dari browser
- lihat state Docker host secara visual

Contoh hasil akhir:

```text
Terraform create EC2
Ansible install Docker
Ansible deploy Portainer
Browser buka http://<public-ip>:9000
```

### Grafana + Prometheus

Monitoring stack cocok untuk mulai observability lab.

Yang bisa dipelajari:
- Prometheus scrape metrics
- Grafana dashboard
- Docker Compose multi-service
- volume persistence untuk data Grafana/Prometheus
- basic monitoring server

Contoh komponen:

```text
prometheus
grafana
node-exporter
cadvisor
```

## 2. Setup reverse proxy

Setelah aplikasi bisa jalan via Docker Compose, next step adalah routing traffic.

Opsi reverse proxy:
- Nginx
- Caddy
- Traefik

Contoh mapping:

```text
http://<public-ip>/portainer -> portainer container
http://<public-ip>/grafana   -> grafana container
http://<public-ip>/app       -> app container
```

Kalau sudah pakai domain:

```text
portainer.example.com -> portainer
grafana.example.com   -> grafana
app.example.com       -> app
```

Yang dipelajari:
- routing HTTP ke container
- Docker network
- reverse proxy config
- expose satu port publik untuk banyak service

## 3. HTTPS otomatis

Setelah reverse proxy jalan, coba HTTPS.

Opsi:
- Caddy auto HTTPS
- Traefik + Let's Encrypt
- Nginx + Certbot

Yang dipelajari:
- TLS certificate
- HTTP to HTTPS redirect
- domain-based routing
- Let's Encrypt flow

Catatan: butuh domain yang mengarah ke public IP EC2.

## 4. Security hardening EC2

Tujuan: bikin server lebih aman daripada default lab.

Ide eksperimen:
- restrict SSH CIDR di Terraform dari `0.0.0.0/0` ke IP pribadi
- disable SSH password login
- install dan konfigurasi UFW
- install fail2ban
- create user deploy non-root
- audit open ports

Yang dipelajari:
- security group vs firewall di OS
- SSH hardening
- least privilege user
- basic server security baseline

## 5. Cloud-init vs Ansible comparison

Tujuan: membandingkan bootstrap via Terraform `user_data` dengan Ansible.

Eksperimen:
- install Docker via cloud-init/user_data
- install Docker via Ansible
- bandingkan hasil dan workflow

Perbandingan konsep:

```text
cloud-init = jalan otomatis saat boot pertama instance
Ansible    = bisa dijalankan ulang kapan saja secara eksplisit
```

Kapan cloud-init cocok:
- bootstrap minimal sekali saat instance pertama dibuat
- install agent awal
- setup user awal

Kapan Ansible cocok:
- konfigurasi bisa berubah
- perlu re-run
- perlu idempotent automation
- deploy aplikasi berulang

## 6. Remote Terraform backend

Saat state Terraform masih lokal, state hanya aman di mesin lokal.

Eksperimen berikutnya:
- simpan state ke S3
- pakai DynamoDB untuk state lock

Target struktur:

```text
terraform state -> S3 bucket
terraform lock  -> DynamoDB table
```

Yang dipelajari:
- remote state
- state locking
- workflow Terraform yang lebih aman
- fondasi kerja tim

Catatan safety:
- S3 backend dan DynamoDB adalah resource cloud nyata
- perlu plan/apply hati-hati
- perlu destroy policy jelas agar tidak meninggalkan biaya kecil yang lupa

## 7. Refactor Terraform ke module

Ini bagian yang perlu dipahami pelan-pelan.

### Apa itu module?

Module Terraform adalah folder reusable yang berisi resource Terraform.

Saat ini resource EC2 langsung ada di root `terraform/main.tf`.

Contoh saat ini:

```text
terraform/
├── main.tf
├── variables.tf
├── outputs.tf
└── envs/
```

Kalau direfactor ke module, resource EC2 bisa dipindah ke:

```text
terraform/
├── main.tf
├── variables.tf
├── outputs.tf
├── envs/
└── modules/
    └── ec2-instance/
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

### Kenapa pakai module?

Module berguna kalau resource mulai ingin dipakai ulang.

Contoh:
- bikin EC2 app server
- bikin EC2 monitoring server
- bikin EC2 bastion
- semua punya pola mirip: AMI, instance type, key name, security group, volume, tags

Tanpa module, `main.tf` bisa makin panjang dan copy-paste.

Dengan module, root config cukup memanggil:

```hcl
module "app_server" {
  source = "./modules/ec2-instance"

  instance_count = 1
  instance_type  = "t3.micro"
  environment    = "dev"
}
```

### Kapan belum perlu module?

Jangan buru-buru kalau resource masih sedikit.

Module belum perlu kalau:
- baru punya 1 jenis EC2
- belum ada duplikasi
- masih sering eksperimen struktur resource

### Kapan mulai masuk akal?

Mulai masuk akal kalau:
- ada 2-3 resource mirip
- ada copy-paste antar env/provider/resource
- root `main.tf` mulai terlalu besar
- ingin membuat pattern reusable

### Rekomendasi untuk repo ini

Jangan langsung refactor besar.

Mulai dengan eksperimen kecil:

```text
1. buat module ec2-instance
2. pindahkan aws_instance saja dulu
3. security group tetap di root
4. validasi output tetap sama
5. baru pertimbangkan pindahkan security group kalau sudah nyaman
```

Tujuannya belajar module tanpa mengubah seluruh desain sekaligus.

## 8. Multi-provider experiment

Eksperimen ini membuktikan konsep:

```text
Terraform = provider-specific
Ansible   = mostly OS-specific
```

Contoh provider berikutnya:
- DigitalOcean
- Proxmox
- GCP
- Azure

Target sederhana:

```text
terraform/digitalocean/ create droplet
ansible/ bootstrap Docker + Compose + NVM ke droplet itu
```

Yang dipelajari:
- struktur multi-provider
- perbedaan resource Terraform tiap provider
- Ansible tetap reusable selama OS/SSH cocok

## 9. Monitoring stack

Deploy monitoring via Docker Compose.

Komponen awal:
- Prometheus
- Grafana
- Node Exporter
- cAdvisor

Yang dipelajari:
- metrics collection
- dashboard Grafana
- scrape config Prometheus
- monitoring Docker host
- monitoring container

Contoh flow:

```text
Ansible deploy monitoring compose
Prometheus scrape node-exporter + cadvisor
Grafana visualize metrics
```

Ini bisa digabung dengan item nomor 1 jika memilih Grafana + Prometheus sebagai app pertama.

## 10. Backup dan restore

Tujuan: belajar disaster recovery sederhana.

Eksperimen:
- backup Docker volume
- backup database Postgres
- upload backup ke S3
- restore ke instance baru

Flow menarik:

```text
create EC2
run app + database
backup data
destroy EC2
create EC2 baru
restore data
app jalan lagi
```

Yang dipelajari:
- persistence Docker volume
- backup strategy
- restore validation
- data survival meskipun instance diganti

## 11. CI/CD GitHub Actions

Tujuan: otomatis validasi saat push ke GitHub.

Workflow awal:
- `terraform fmt -check`
- `terraform validate`
- Ansible syntax check
- markdown lint optional

Contoh pipeline:

```text
push PR
GitHub Actions run checks
kalau valid, baru boleh review/apply manual
```

Yang dipelajari:
- CI untuk IaC
- validasi otomatis
- guardrail sebelum merge

## 12. Blue-green / rolling deployment sederhana

Tujuan: belajar deployment tanpa langsung replace app di satu server.

Contoh:

```text
app-v1 jalan di instance A
app-v2 jalan di instance B
traffic dipindah dari A ke B
```

Dengan Docker Compose:
- deploy versi baru di port/container berbeda
- test health check
- switch reverse proxy target

Dengan AWS:
- pakai Load Balancer
- target group A/B
- health check

Yang dipelajari:
- deployment strategy
- rollback
- health check
- zero/minimal downtime mindset

## 13. AWS Load Balancer

Terraform resource yang bisa dicoba:
- ALB
- Target Group
- Listener
- Security Group untuk ALB
- attachment EC2 ke target group

Flow:

```text
internet -> ALB -> EC2 app server
```

Yang dipelajari:
- load balancer concept
- health check
- listener port 80/443
- target group
- decouple public traffic dari EC2 langsung

Ini cocok setelah sudah punya app Docker Compose yang jalan di EC2.

## 14. Private subnet + NAT Gateway

Ini masuk AWS networking lebih advanced.

Target arsitektur:

```text
public subnet  -> ALB / bastion
private subnet -> EC2 app
NAT gateway    -> outbound internet dari private subnet
```

Yang dipelajari:
- VPC
- subnet public/private
- route table
- internet gateway
- NAT gateway
- security group layering

Catatan: NAT Gateway bisa menambah biaya, jadi perlu hati-hati untuk lab.

## 15. IAM role untuk EC2

Tujuan: server/container bisa akses AWS tanpa menyimpan static AWS key.

Eksperimen:
- buat IAM role
- buat instance profile
- attach ke EC2
- beri policy akses S3 terbatas
- test upload/download dari EC2 ke S3

Use case:
- app upload file ke S3
- backup database ke S3
- monitoring agent kirim data ke AWS service

Yang dipelajari:
- IAM role
- instance profile
- least privilege policy
- credential otomatis via metadata service

## Rekomendasi urutan praktis

Urutan paling enak untuk lab ini:

```text
1. Deploy Portainer atau Grafana + Prometheus via Docker Compose
2. Tambah reverse proxy
3. Tambah HTTPS/domain
4. Tambah security hardening
5. Bandingkan cloud-init vs Ansible
6. Tambah remote backend S3 + DynamoDB lock
7. Pelajari module Terraform pelan-pelan
8. Coba multi-provider sederhana
9. Perkuat monitoring stack
10. Tambah backup/restore
11. Tambah CI/CD validation
12. Coba blue-green deployment
13. Tambah AWS Load Balancer
14. Coba private subnet + NAT
15. Tambah IAM role untuk EC2
```
