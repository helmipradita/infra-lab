# 10 - Playbooks, Roles, dan Jinja Templates

Dokumen ini menjelaskan file Ansible yang dipakai untuk bootstrap host dan deploy Portainer Agent/Monitoring.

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

## Playbooks

### `ansible/site.yml`

Bootstrap host EC2:

- install Docker Engine
- install Docker Compose plugin
- optional install NVM + Node.js LTS

```bash
ansible-playbook site.yml --limit dev
```

### `ansible/playbooks/deploy-portainer-agent.yml`

Deploy Portainer Agent di direct port `9001` untuk dikelola dari Portainer Server central.

```bash
ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev
```

### `ansible/playbooks/deploy-monitoring.yml`

Deploy monitoring stack:

- Prometheus `:9090`
- Grafana `:3000`
- Node Exporter internal Docker network
- cAdvisor internal Docker network

```bash
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## Role Portainer Agent

### `ansible/roles/portainer_agent/tasks/main.yml`

Task utama:

1. membuat folder `/opt/portainer-agent`
2. render `docker-compose.yml`
3. menjalankan `docker compose up -d`
4. menampilkan status compose

### `ansible/roles/portainer_agent/templates/docker-compose.yml.j2`

Template menjalankan container `portainer/agent:latest` dengan bind Docker socket dan Docker volumes:

```yaml
ports:
  - "9001:9001"
volumes:
  - /var/run/docker.sock:/var/run/docker.sock
  - /var/lib/docker/volumes:/var/lib/docker/volumes
```

## Role Monitoring Stack

### `ansible/roles/monitoring_stack/tasks/main.yml`

Task utama:

1. membuat folder `/opt/monitoring`
2. render compose monitoring
3. render konfigurasi Prometheus
4. membuat folder provisioning datasource Grafana
5. render datasource Prometheus untuk Grafana
6. menjalankan `docker compose up -d`
7. menampilkan status compose

### `ansible/roles/monitoring_stack/templates/docker-compose.yml.j2`

Template menjalankan:

- `prometheus` direct port `9090`
- `grafana` direct port `3000`
- `node-exporter` internal Docker network
- `cadvisor` internal Docker network

Grafana juga mount folder provisioning datasource:

```yaml
volumes:
  - ./provisioning/datasources:/etc/grafana/provisioning/datasources:ro
```

### `ansible/roles/monitoring_stack/templates/datasources/prometheus.yml.j2`

Template ini membuat datasource Prometheus otomatis di Grafana.

```yaml
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    uid: prometheus
    url: http://prometheus:9090
    isDefault: true
```

```mermaid
flowchart LR
    Template["datasources/prometheus.yml.j2"] --> Rendered["/opt/monitoring/provisioning/datasources/prometheus.yml"]
    Rendered --> Mount["/etc/grafana/provisioning/datasources"]
    Mount --> Grafana["Grafana auto-load datasource"]
```

### `ansible/roles/monitoring_stack/templates/prometheus.yml.j2`

Target scrape Prometheus:

```yaml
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

## Validasi

```bash
ansible dev -m ping
ansible-playbook site.yml --syntax-check
ansible-playbook playbooks/deploy-portainer-agent.yml --syntax-check
ansible-playbook playbooks/deploy-monitoring.yml --syntax-check
```

Setelah deploy:

```bash
curl -I http://<public-ip>:9001
curl -I http://<public-ip>:3000
curl -I http://<public-ip>:9090/targets
```
