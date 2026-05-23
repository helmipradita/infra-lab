# 09 - Traefik Reverse Proxy

## Kenapa Traefik

Traefik dipilih karena cocok untuk lab berbasis Docker Compose:

- membaca container Docker via labels
- routing service tanpa banyak config manual
- metrics Prometheus bawaan
- mudah diarahkan ke domain/subdomain nanti
- tetap portable karena jalan sebagai container

## Flow saat ini

```mermaid
flowchart LR
    U[Browser] --> T[Traefik :80/:443]
    T --> P[Portainer]
    T --> G[Grafana]
    T --> M[Prometheus]
    M --> TM[Traefik metrics]
    M --> NE[Node Exporter]
    M --> CA[cAdvisor]
```

## Mode akses awal

Karena belum ada domain, mode awal memakai public IP dan path. Public IP diambil otomatis dari `inventory_hostname`, yaitu IP yang kamu tulis di `inventory/hosts`:

```text
http://54.89.35.150/traefik/
http://54.89.35.150/portainer/
http://54.89.35.150/grafana/
http://54.89.35.150/prometheus/
```

Direct port masih boleh dipakai untuk debug lab:

```text
http://54.89.35.150:9000  -> Portainer
http://54.89.35.150:3000  -> Grafana
http://54.89.35.150:9090  -> Prometheus
```

Arah final setelah Traefik stabil: akses service lewat Traefik dan tutup port app langsung dari security group.

## Deploy order

```bash
ansible-playbook site.yml --limit dev
ansible-playbook playbooks/deploy-traefik.yml --limit dev
ansible-playbook playbooks/deploy-portainer.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## Docker network

Semua service yang diroute Traefik join network bersama:

```text
traefik_public
```

Traefik memakai Docker provider dan hanya membaca container yang diberi label:

```yaml
traefik.enable=true
```

## Prometheus scrape Traefik

Traefik metrics diexpose internal di Docker network:

```text
traefik:8082/metrics
```

Prometheus scrape target:

```yaml
- job_name: traefik
  static_configs:
    - targets:
        - traefik:8082
```

## Update IP setelah Terraform apply

Kalau EC2 direcreate dan IP berubah, cukup edit satu file:

```text
ansible/inventory/hosts
```

Contoh:

```ini
[dev]
<public-ip-baru>
```

Traefik, Portainer, Grafana, dan Prometheus akan memakai IP itu otomatis via `inventory_hostname`.

## Domain mode nanti

Jika sudah punya domain, set variable:

```yaml
traefik_domain: "example.com"
```

Lalu routing bisa diarahkan ke:

```text
traefik.example.com
portainer.example.com
grafana.example.com
prometheus.example.com
```

HTTPS otomatis dengan Let's Encrypt belum diaktifkan di phase ini. Itu bisa jadi phase lanjutan setelah DNS/domain siap.

## Catatan multi-server

Network Docker bridge seperti `traefik_public` hanya berlaku di satu host.

Kalau nanti ada 2+ server, opsi lanjutnya:

1. Docker Swarm + overlay network
2. tiap server punya Traefik sendiri di belakang ALB/NLB/DNS
3. Traefik file provider untuk backend IP lintas host

Untuk sekarang, dev masih single EC2, jadi single-host Traefik adalah langkah paling aman.

## Security note

Portainer punya akses ke Docker socket:

```text
/var/run/docker.sock
```

Jangan biarkan akses public terlalu lama tanpa proteksi. Untuk lab boleh, tapi nanti sebaiknya:

- pakai domain + HTTPS
- tambah auth/middleware
- batasi source CIDR di security group
- atau taruh di VPN/private access
