# Plan - Docker Compose Apps dan Monitoring Stack

Plan ini fokus ke eksperimen nomor 1 dan 9:

1. Deploy aplikasi Docker Compose sederhana
2. Bangun monitoring stack dengan Grafana + Prometheus

Nomor 8 multi-provider ditunda karena butuh persiapan akun/provider lain seperti DigitalOcean.

## Tujuan besar

Membuat lab end-to-end:

```text
Terraform create EC2 AWS
Ansible bootstrap Docker + Compose + NVM
Ansible deploy aplikasi Docker Compose
Ansible deploy monitoring stack
Browser akses service dari public IP EC2
```

## Kondisi saat ini

Yang sudah tersedia:

- Terraform bisa create/destroy EC2 AWS
- Terraform output public IP
- Ansible inventory dev sudah bisa connect ke EC2
- Ansible sudah berhasil install:
  - Docker Engine
  - Docker Compose plugin
  - NVM
  - Node.js LTS
- `ansible-playbook site.yml --limit dev` sudah sukses

## Scope plan

Plan ini hanya fokus ke:

- Portainer sebagai Docker management UI
- Grafana + Prometheus sebagai monitoring stack
- Node Exporter untuk host metrics
- cAdvisor untuk container metrics
- Docker Compose based deployment
- Ansible role/playbook untuk deploy stack

Di luar scope untuk tahap ini:

- HTTPS/domain
- reverse proxy advanced
- alerting production
- remote backend Terraform
- multi-provider
- private subnet/NAT
- ALB

Hal-hal itu bisa jadi tahap lanjutan setelah stack dasar stabil.

---

# Phase 1 - Desain target arsitektur

## Target awal

Satu EC2 dev menjalankan beberapa container:

```text
EC2 Ubuntu
├── Docker Engine
├── Docker Compose plugin
├── Portainer
├── Prometheus
├── Grafana
├── Node Exporter
└── cAdvisor
```

## Port yang digunakan

Default port yang umum:

```text
Portainer   -> 9000
Grafana     -> 3000
Prometheus  -> 9090
NodeExporter-> 9100
cAdvisor    -> 8080
```

Untuk lab awal, service bisa diexpose langsung dari EC2 public IP.

Contoh akses:

```text
http://<public-ip>:9000  -> Portainer
http://<public-ip>:3000  -> Grafana
http://<public-ip>:9090  -> Prometheus
http://<public-ip>:8080  -> cAdvisor
```

## Catatan security

Expose langsung port monitoring ke internet tidak ideal untuk production.

Untuk lab boleh sementara, tapi perlu sadar risiko.

Tahap setelah ini sebaiknya:

- batasi security group ke IP pribadi
- atau pakai reverse proxy + basic auth
- atau pakai VPN / Tailscale
- atau tidak expose Prometheus/cAdvisor ke public internet

---

# Phase 2 - Terraform changes yang mungkin dibutuhkan

## Kenapa perlu update Terraform?

Security group saat ini membuka:

```text
22  SSH
80  HTTP
443 HTTPS
```

Agar bisa akses Portainer/Grafana/Prometheus langsung dari browser, perlu buka port tambahan.

## Opsi A - Buka port langsung untuk lab

Tambahkan ingress:

```text
9000  Portainer
3000  Grafana
9090  Prometheus
8080  cAdvisor
9100  Node Exporter optional, biasanya tidak perlu public
```

Rekomendasi:

- `9000` boleh dibuka sementara untuk Portainer
- `3000` boleh dibuka sementara untuk Grafana
- `9090`, `8080`, `9100` lebih baik tidak public kalau tidak perlu

Prometheus bisa tetap diakses hanya antar-container melalui Docker network.

## Opsi B - Pakai port 80 via reverse proxy

Tidak buka banyak port.

Nanti pakai Nginx/Caddy/Traefik:

```text
http://<public-ip>/portainer
http://<public-ip>/grafana
http://<public-ip>/prometheus
```

Tapi ini masuk tahap reverse proxy, jadi tidak perlu dulu untuk plan awal.

## Rekomendasi untuk tahap awal

Untuk simpel:

```text
Buka 9000 untuk Portainer
Buka 3000 untuk Grafana
Jangan expose 9090/8080/9100 dulu jika tidak perlu
```

Prometheus dan cAdvisor bisa tetap jalan di Docker network internal.

## Terraform variable yang bisa ditambahkan nanti

Daripada hardcode port monitoring, bisa bikin variable:

```hcl
variable "extra_ingress_rules" {
  type = list(object({
    description = string
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = list(string)
  }))
  default = []
}
```

Lalu di `envs/dev.tfvars`:

```hcl
extra_ingress_rules = [
  {
    description = "Grafana"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  },
  {
    description = "Portainer"
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
]
```

Atau untuk lebih sederhana di awal, tambah ingress manual dulu.

---

# Phase 3 - Struktur Ansible yang disarankan

## Struktur baru

Tambahkan roles khusus app:

```text
ansible/
├── playbooks/
│   ├── deploy-portainer.yml
│   └── deploy-monitoring.yml
├── roles/
│   ├── portainer/
│   │   ├── tasks/main.yml
│   │   └── templates/docker-compose.yml.j2
│   └── monitoring_stack/
│       ├── tasks/main.yml
│       ├── templates/docker-compose.yml.j2
│       └── templates/prometheus.yml.j2
└── inventory/
    └── group_vars/
        └── dev.yml
```

Alternatif sederhana:

```text
ansible/
├── deploy-portainer.yml
├── deploy-monitoring.yml
└── roles/
```

Karena project mulai bertambah, lebih rapi pakai folder `playbooks/`.

## Kenapa dipisah dari `site.yml`?

`site.yml` saat ini berfungsi untuk bootstrap base server:

```text
Docker
Compose
NVM
```

Deploy aplikasi sebaiknya playbook terpisah:

```text
site.yml                 -> bootstrap server
playbooks/deploy-*.yml   -> deploy aplikasi/stack
```

Ini membuat workflow jelas:

```bash
ansible-playbook site.yml --limit dev
ansible-playbook playbooks/deploy-portainer.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

---

# Phase 4 - Plan Portainer

## Tujuan Portainer

Portainer dipakai untuk melihat dan mengelola Docker host dari UI.

Yang bisa dilakukan:

- lihat container berjalan
- lihat image
- lihat volume
- lihat network
- restart container
- inspect container

## Target direktori remote

Di EC2:

```text
/opt/portainer/
└── docker-compose.yml
```

## Docker Compose Portainer

Compose yang kemungkinan dipakai:

```yaml
services:
  portainer:
    image: portainer/portainer-ce:latest
    container_name: portainer
    restart: unless-stopped
    ports:
      - "9000:9000"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - portainer_data:/data

volumes:
  portainer_data:
```

## Ansible role Portainer

Role tasks:

```text
1. buat folder /opt/portainer
2. render docker-compose.yml dari template
3. jalankan docker compose up -d
4. cek container status
```

Command Ansible kira-kira:

```yaml
- name: Deploy Portainer
  command: docker compose up -d
  args:
    chdir: /opt/portainer
```

## Playbook Portainer

```yaml
---
- name: Deploy Portainer
  hosts: ec2
  become: true
  roles:
    - role: portainer
```

Run:

```bash
ansible-playbook playbooks/deploy-portainer.yml --limit dev
```

## Verifikasi

Browser:

```text
http://54.89.35.150:9000
```

Server:

```bash
docker ps
docker compose -f /opt/portainer/docker-compose.yml ps
```

## Catatan security Portainer

Portainer memberi akses management Docker.

Untuk lab boleh, tapi hati-hati karena jika exposed public:

- orang bisa coba brute force login
- Portainer adalah control plane Docker
- sebaiknya batasi security group ke IP pribadi

---

# Phase 5 - Plan Monitoring Stack

## Tujuan monitoring stack

Monitoring stack dipakai untuk melihat kondisi EC2 dan container.

Komponen:

```text
Grafana      -> dashboard UI
Prometheus   -> metrics database/scraper
Node Exporter-> metrics host Linux
cAdvisor     -> metrics container Docker
```

## Target direktori remote

Di EC2:

```text
/opt/monitoring/
├── docker-compose.yml
└── prometheus.yml
```

## Docker network

Semua service monitoring sebaiknya masuk network yang sama:

```yaml
networks:
  monitoring:
```

## Compose monitoring stack

Draft compose:

```yaml
services:
  prometheus:
    image: prom/prometheus:latest
    container_name: prometheus
    restart: unless-stopped
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml:ro
      - prometheus_data:/prometheus
    ports:
      - "9090:9090"
    networks:
      - monitoring

  grafana:
    image: grafana/grafana:latest
    container_name: grafana
    restart: unless-stopped
    volumes:
      - grafana_data:/var/lib/grafana
    ports:
      - "3000:3000"
    networks:
      - monitoring

  node-exporter:
    image: prom/node-exporter:latest
    container_name: node-exporter
    restart: unless-stopped
    pid: host
    volumes:
      - /:/host:ro,rslave
    command:
      - --path.rootfs=/host
    networks:
      - monitoring

  cadvisor:
    image: gcr.io/cadvisor/cadvisor:latest
    container_name: cadvisor
    restart: unless-stopped
    privileged: true
    volumes:
      - /:/rootfs:ro
      - /var/run:/var/run:ro
      - /sys:/sys:ro
      - /var/lib/docker/:/var/lib/docker:ro
    networks:
      - monitoring

volumes:
  prometheus_data:
  grafana_data:

networks:
  monitoring:
```

Catatan:
- Untuk akses awal, Grafana port `3000` dibuka.
- Prometheus `9090` bisa dibuka sementara atau tidak diexpose public.
- Node Exporter tidak perlu expose public.
- cAdvisor tidak perlu expose public.

## Prometheus config

Draft `prometheus.yml`:

```yaml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: prometheus
    static_configs:
      - targets:
          - prometheus:9090

  - job_name: node-exporter
    static_configs:
      - targets:
          - node-exporter:9100

  - job_name: cadvisor
    static_configs:
      - targets:
          - cadvisor:8080
```

## Ansible role monitoring_stack

Role tasks:

```text
1. buat folder /opt/monitoring
2. render docker-compose.yml
3. render prometheus.yml
4. jalankan docker compose up -d
5. cek container status
```

## Playbook monitoring

```yaml
---
- name: Deploy monitoring stack
  hosts: ec2
  become: true
  roles:
    - role: monitoring_stack
```

Run:

```bash
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## Verifikasi

Browser:

```text
http://54.89.35.150:3000
```

Default Grafana biasanya:

```text
username: admin
password: admin
```

Prometheus targets:

```text
http://54.89.35.150:9090/targets
```

Jika Prometheus tidak diexpose, cek dari server:

```bash
docker exec prometheus wget -qO- http://localhost:9090/-/ready
```

Server:

```bash
docker ps
docker compose -f /opt/monitoring/docker-compose.yml ps
```

---

# Phase 6 - Grafana dashboard plan

## Manual dashboard dulu

Untuk tahap awal, dashboard bisa dibuat manual dari UI Grafana.

Add data source:

```text
Type: Prometheus
URL : http://prometheus:9090
```

Karena Grafana dan Prometheus ada di Docker network yang sama, Grafana bisa akses Prometheus via service name.

## Dashboard yang bisa dicoba

Dashboard host:
- CPU usage
- memory usage
- disk usage
- network traffic

Dashboard container:
- container CPU
- container memory
- container network
- container restart/status

## Tahap lanjutan

Setelah manual berhasil, baru automation:

```text
provision Grafana datasource via file
provision dashboard JSON via file
```

Struktur nanti:

```text
/opt/monitoring/grafana/provisioning/datasources/prometheus.yml
/opt/monitoring/grafana/provisioning/dashboards/*.json
```

Tapi jangan langsung di awal agar tidak terlalu kompleks.

---

# Phase 7 - Variabel Ansible yang bisa disiapkan

Di `inventory/group_vars/dev.yml` bisa ditambah nanti:

```yaml
portainer_enabled: true
monitoring_enabled: true

portainer_dir: /opt/portainer
monitoring_dir: /opt/monitoring

grafana_port: 3000
portainer_port: 9000
prometheus_port: 9090
```

Tapi untuk awal bisa hardcode dulu di role agar mudah dibaca.

Setelah stabil, baru dibuat variable.

---

# Phase 8 - Urutan implementasi yang disarankan

## Step 1 - Terraform port access

Pastikan security group membuka minimal:

```text
9000 Portainer
3000 Grafana
```

Optional sementara:

```text
9090 Prometheus
```

## Step 2 - Buat role Portainer

Files:

```text
ansible/playbooks/deploy-portainer.yml
ansible/roles/portainer/tasks/main.yml
ansible/roles/portainer/templates/docker-compose.yml.j2
```

## Step 3 - Deploy Portainer ke dev

```bash
cd ansible
ansible-playbook playbooks/deploy-portainer.yml --limit dev
```

Verifikasi:

```text
http://54.89.35.150:9000
```

## Step 4 - Buat role monitoring_stack

Files:

```text
ansible/playbooks/deploy-monitoring.yml
ansible/roles/monitoring_stack/tasks/main.yml
ansible/roles/monitoring_stack/templates/docker-compose.yml.j2
ansible/roles/monitoring_stack/templates/prometheus.yml.j2
```

## Step 5 - Deploy monitoring ke dev

```bash
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

Verifikasi:

```text
http://54.89.35.150:3000
```

## Step 6 - Setup Grafana datasource manual

Data source:

```text
Prometheus URL: http://prometheus:9090
```

## Step 7 - Import dashboard manual

Cari dashboard untuk:

```text
Node Exporter
Docker / cAdvisor
```

Atau buat dashboard sederhana manual.

---

# Phase 9 - Risiko dan perhatian

## Security group terlalu terbuka

Portainer dan Grafana jangan terlalu lama public open.

Rekomendasi:

```text
cidr_blocks = ["<IP_PUBLIK_KAMU>/32"]
```

Bukan:

```text
cidr_blocks = ["0.0.0.0/0"]
```

## Portainer sangat sensitif

Portainer punya akses Docker socket:

```text
/var/run/docker.sock
```

Artinya kalau Portainer compromised, attacker bisa kontrol Docker host.

Untuk lab boleh, tapi harus sadar risiko.

## Data Grafana/Prometheus perlu volume

Agar data tidak hilang saat container restart, gunakan Docker volume:

```text
grafana_data
prometheus_data
portainer_data
```

Tapi kalau EC2 destroy, volume ikut hilang karena volume ada di instance itu.

Backup/restore bisa jadi eksperimen berikutnya.

---

# Phase 10 - Definition of Done

Plan ini dianggap selesai kalau:

- Portainer bisa diakses dari browser
- Grafana bisa diakses dari browser
- Prometheus berhasil scrape target:
  - prometheus
  - node-exporter
  - cadvisor
- Grafana datasource Prometheus berhasil connected
- Minimal satu dashboard menampilkan metrics EC2/container
- Semua deploy dijalankan via Ansible playbook
- Docker Compose files berada di `/opt/...` pada EC2
- Tidak ada secret masuk git

## Command akhir yang diharapkan

```bash
cd terraform
terraform workspace select dev
terraform apply -var-file=envs/dev.tfvars

cd ../ansible
ansible-playbook site.yml --limit dev
ansible-playbook playbooks/deploy-portainer.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

Output akhir:

```text
http://<public-ip>:9000 -> Portainer
http://<public-ip>:3000 -> Grafana
```
