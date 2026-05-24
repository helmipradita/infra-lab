# 11 - Playbooks, Roles, dan Jinja Templates

Dokumen ini menjelaskan file-file Ansible yang dipakai untuk deploy Traefik, Portainer, dan Monitoring Stack, termasuk arti file `.yml.j2`.

## Mental model

```text
Playbook = tombol run
Role     = kumpulan task untuk satu tujuan
Task     = langkah kerja detail
Template = cetakan config yang dirender menjadi file final
```

```mermaid
flowchart TB
    User["User menjalankan ansible-playbook"] --> Playbook["playbooks/deploy-*.yml"]
    Playbook --> Role["roles/<nama_role>/"]
    Role --> Tasks["tasks/main.yml"]
    Tasks --> Template["templates/*.yml.j2"]
    Template --> Rendered["file final di server\n/opt/<stack>/docker-compose.yml"]
    Rendered --> Docker["docker compose up -d"]
```

## File playbook yang belum di-add

### `ansible/playbooks/deploy-traefik.yml`

Playbook untuk deploy Traefik.

Fungsinya:

```text
pasang reverse proxy utama di depan container-container
```

Run:

```bash
ansible-playbook playbooks/deploy-traefik.yml --limit dev
```

### `ansible/playbooks/deploy-portainer.yml`

Playbook untuk deploy Portainer.

Fungsinya:

```text
install/jalankan Portainer sebagai Docker management UI
```

Run:

```bash
ansible-playbook playbooks/deploy-portainer.yml --limit dev
```

### `ansible/playbooks/deploy-monitoring.yml`

Playbook untuk deploy monitoring stack.

Fungsinya:

```text
deploy Grafana + Prometheus + Node Exporter + cAdvisor
```

Run:

```bash
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## File role Docker/NVM yang berubah

### `ansible/roles/docker/tasks/main.yml`

Changes penting:

```text
arch=amd64 -> arch={{ docker_apt_arch }}
name: ubuntu -> name: {{ ansible_user }}
```

Fungsinya supaya role Docker tidak hardcode user `ubuntu` dan arsitektur Docker APT repo.

Source of truth sekarang:

```yaml
ansible_user: dari inventory/hosts
docker_apt_arch: dari group_vars/all.yml
```

### `ansible/roles/nvm_lts/tasks/main.yml`

Changes penting:

```text
/home/ubuntu -> {{ ansible_user_home }}
v0.40.3      -> {{ nvm_version }}
lts/*        -> {{ node_lts_alias }}
```

Fungsinya supaya NVM tidak hardcode ke user/path tertentu.

Source of truth sekarang:

```yaml
ansible_user_home: dari group_vars/all.yml
nvm_version: dari group_vars/all.yml
node_lts_alias: dari group_vars/all.yml
```

## Role Traefik

### `ansible/roles/traefik/tasks/main.yml`

Task utama untuk deploy Traefik.

Fungsinya:

1. membuat Docker network `traefik_public`
2. membuat folder `/opt/traefik`
3. render `docker-compose.yml`
4. render `dynamic.yml`
5. menjalankan `docker compose up -d`
6. menampilkan status dan URL

```mermaid
flowchart TB
    T1["Create Docker network\ntraefik_public"] --> T2["Create folder\n/opt/traefik"]
    T2 --> T3["Render docker-compose.yml"]
    T3 --> T4["Render dynamic.yml"]
    T4 --> T5["docker compose up -d"]
    T5 --> T6["docker compose ps"]
```

### `ansible/roles/traefik/templates/docker-compose.yml.j2`

Template Docker Compose untuk Traefik.

Fungsinya:

- menjalankan `traefik:v3.4`
- expose port `80` dan `443`
- enable Docker provider
- enable dashboard
- enable Prometheus metrics
- membaca Docker labels dari container lain
- routing `/traefik` ke dashboard internal

### `ansible/roles/traefik/templates/dynamic.yml.j2`

Template dynamic config Traefik.

Fungsinya sekarang untuk middleware:

```text
traefik-stripprefix
portainer-stripprefix
prometheus-stripprefix
```

Contoh fungsi `StripPrefix`:

```text
/portainer/login -> /login
```

## Role Portainer

### `ansible/roles/portainer/tasks/main.yml`

Task utama untuk deploy Portainer.

Fungsinya:

1. membuat folder `/opt/portainer`
2. render Docker Compose Portainer
3. menjalankan `docker compose up -d`
4. menampilkan status container

### `ansible/roles/portainer/templates/docker-compose.yml.j2`

Template Docker Compose untuk Portainer.

Fungsinya:

- menjalankan image `portainer/portainer-ce`
- mount Docker socket `/var/run/docker.sock`
- menyimpan data ke volume `portainer_data`
- join network `traefik_public`
- memberi label Traefik untuk route `/portainer`

```mermaid
flowchart LR
    Browser[Browser] -->|"/portainer"| Traefik[Traefik]
    Traefik --> Portainer["Portainer :9000"]
    Portainer --> DockerSock["/var/run/docker.sock"]
```

## Role Monitoring Stack

### `ansible/roles/monitoring_stack/tasks/main.yml`

Task utama untuk deploy monitoring stack.

Fungsinya:

1. membuat folder `/opt/monitoring`
2. render Docker Compose monitoring
3. render config Prometheus
4. menjalankan `docker compose up -d`
5. menampilkan status container

### `ansible/roles/monitoring_stack/templates/docker-compose.yml.j2`

Template Docker Compose untuk monitoring stack.

Service yang dibuat:

```text
prometheus
grafana
node-exporter
cadvisor
```

Fungsinya:

- Prometheus scrape metrics
- Grafana sebagai dashboard UI
- Node Exporter untuk metrics host
- cAdvisor untuk metrics container
- Grafana dan Prometheus join network Traefik
- memberi label Traefik untuk `/grafana` dan `/prometheus`

```mermaid
flowchart TB
    Traefik[Traefik] -->|"/grafana"| Grafana["Grafana :3000"]
    Traefik -->|"/prometheus"| Prometheus["Prometheus :9090"]
    Prometheus --> NodeExporter["Node Exporter :9100"]
    Prometheus --> CAdvisor["cAdvisor :8080"]
    Prometheus --> TraefikMetrics["Traefik metrics :8082"]
```

### `ansible/roles/monitoring_stack/templates/prometheus.yml.j2`

Template config Prometheus.

Scrape target saat ini:

```text
prometheus:9090
traefik:8082
node-exporter:9100
cadvisor:8080
```

Fungsinya agar Prometheus tahu metrics harus diambil dari mana.

## Apa itu file `.yml.j2`?

`.yml.j2` berarti:

```text
YAML file + Jinja2 template
```

- `.yml` = hasil akhirnya file YAML
- `.j2` = file itu masih template Jinja2 yang dirender Ansible

Contoh template:

```yaml
networks:
  - {{ traefik_network_name }}
```

Saat Ansible jalan, variable itu dirender menjadi:

```yaml
networks:
  - traefik_public
```

Jadi file `.yml.j2` bukan file final yang langsung dipakai Docker. Itu adalah **cetakan**.

Ansible akan render menjadi file final di server:

```text
/opt/monitoring/docker-compose.yml
/opt/traefik/docker-compose.yml
/opt/monitoring/prometheus.yml
```

## Kenapa pakai `.j2`?

Karena config bisa dinamis.

Contoh:

```jinja2
{% if traefik_domain %}
Host(`grafana.{{ traefik_domain }}`)
{% else %}
Host(`{{ inventory_hostname }}`) && PathPrefix(`/grafana`)
{% endif %}
```

Artinya:

- kalau punya domain, pakai subdomain
- kalau belum punya domain, pakai public IP + path

Satu template bisa dipakai untuk banyak kondisi:

```text
dev / qa / prod
IP mode / domain mode
single host / multi host nanti
```

## Alur render template

```mermaid
sequenceDiagram
    participant User
    participant Ansible
    participant Template as .yml.j2 template
    participant Remote as EC2 /opt folder
    participant Docker

    User->>Ansible: ansible-playbook deploy-monitoring.yml
    Ansible->>Template: baca docker-compose.yml.j2
    Ansible->>Ansible: isi variable inventory_hostname, traefik_network_name, dll
    Ansible->>Remote: tulis docker-compose.yml final
    Ansible->>Docker: docker compose up -d
```

## Ringkasan cepat

```text
.yml     = config final
.yml.j2  = template config yang dirender Ansible
```

```text
playbook -> role -> task -> template -> file final -> docker compose up
```
