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
- Loki internal Docker network
- Grafana Alloy internal Docker network untuk Docker logs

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
4. membuat folder alert rules Prometheus
5. render alert rules Prometheus
6. render konfigurasi Loki
7. render konfigurasi Grafana Alloy
8. membuat folder provisioning datasource Grafana
9. render datasource Prometheus dan Loki untuk Grafana
10. membuat folder provisioning dashboard Grafana
11. render provider dashboard cAdvisor untuk Grafana
12. render dashboard cAdvisor Docker Insights
13. menjalankan `docker compose up -d`
14. menampilkan status compose

### `ansible/roles/monitoring_stack/templates/docker-compose.yml.j2`

Template menjalankan:

- `prometheus` direct port `9090`, mount config dan alert rules
- `grafana` direct port `3000`
- `node-exporter` internal Docker network
- `cadvisor` internal Docker network
- `loki` internal Docker network, tanpa public port
- `alloy` internal Docker network, collect Docker logs ke Loki

Prometheus mount konfigurasi dan alert rules, lalu membatasi TSDB retention metrics:

```yaml
command:
  - --config.file=/etc/prometheus/prometheus.yml
  - --storage.tsdb.path=/prometheus
  - --storage.tsdb.retention.time={{ prometheus_retention_time }}
  - --storage.tsdb.retention.size={{ prometheus_retention_size }}
volumes:
  - ./prometheus.yml:/etc/prometheus/prometheus.yml:ro
  - ./alert_rules:/etc/prometheus/alert_rules:ro
```

Grafana juga mount folder provisioning datasource dan dashboard:

```yaml
volumes:
  - ./provisioning/datasources:/etc/grafana/provisioning/datasources:ro
  - ./provisioning/dashboards:/etc/grafana/provisioning/dashboards:ro
```

Template ini juga merender Docker resource limit jika `docker_compose_resource_limits_enabled: true`:

```yaml
mem_limit: "{{ docker_compose_resource_limits['grafana'].mem_limit }}"
cpus: "{{ docker_compose_resource_limits['grafana'].cpus }}"
```

Setiap service juga memakai Docker `json-file` log rotation agar stdout/stderr container tidak membesar tanpa batas:

```yaml
logging:
  driver: json-file
  options:
    max-size: "{{ docker_log_max_size }}"
    max-file: "{{ docker_log_max_file }}"
```

Nilai limit dan log rotation berasal dari `inventory/group_vars/all.yml` dan bisa dioverride per env.

### `ansible/roles/monitoring_stack/templates/datasources/datasources.yml.j2`

Template ini membuat datasource Prometheus dan Loki otomatis di Grafana.

```yaml
apiVersion: 1

prune: true

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    uid: prometheus
    url: http://prometheus:9090
    isDefault: true

  - name: Loki
    type: loki
    access: proxy
    uid: loki
    url: http://loki:3100
    isDefault: false
```

```mermaid
flowchart LR
    Template["datasources/datasources.yml.j2"] --> Rendered["/opt/monitoring/provisioning/datasources/datasources.yml"]
    Rendered --> Mount["/etc/grafana/provisioning/datasources"]
    Mount --> Grafana["Grafana auto-load datasources"]
```

### `ansible/roles/monitoring_stack/templates/dashboards/cadvisor.yml.j2`

Template ini membuat dashboard provider agar Grafana membaca file JSON dashboard dari folder provisioning.

```yaml
apiVersion: 1

providers:
  - name: cAdvisor Docker Insights
    type: file
    options:
      path: /etc/grafana/provisioning/dashboards
```

### `ansible/roles/monitoring_stack/templates/dashboards/cadvisor-dashboard.json.j2`

Template ini membuat dashboard `cAdvisor Docker Insights` otomatis di Grafana dengan datasource UID `prometheus`.

```text
UID: cadvisor-docker-insights
Datasource UID: prometheus
```

Dashboard menampilkan ringkasan dasar container:

- jumlah container berjalan
- pemakaian CPU
- pemakaian memory dan cache
- traffic network receive/send
- disk I/O read/write
- activity container

```mermaid
flowchart LR
    Provider["dashboards/cadvisor.yml.j2"] --> Folder["/etc/grafana/provisioning/dashboards"]
    Dashboard["cadvisor-dashboard.json.j2"] --> Folder
    Folder --> Grafana["Grafana auto-load dashboard"]
    Grafana --> Prometheus["Datasource uid: prometheus"]
```

### `ansible/roles/monitoring_stack/templates/loki.yml.j2`

Template ini membuat konfigurasi Loki single-node dengan filesystem storage di volume Docker `loki_data`.

```yaml
auth_enabled: false

server:
  http_listen_port: 3100

schema_config:
  configs:
    - store: tsdb
      object_store: filesystem
      schema: v13
```

Loki tidak diekspos ke public port. Grafana mengakses Loki lewat Docker network internal dengan URL `http://loki:3100`.

Retention log Loki dibatasi lewat `limits_config` dan compactor:

```yaml
limits_config:
  retention_period: {{ loki_retention_period }}

compactor:
  working_directory: /loki/compactor
  retention_enabled: true
  delete_request_store: filesystem
```

### `ansible/roles/monitoring_stack/templates/alloy.config.alloy.j2`

Template ini membuat pipeline Grafana Alloy untuk Docker logs:

```text
discovery.docker -> discovery.relabel -> loki.source.docker -> loki.process -> loki.write
```

Label utama yang dipakai untuk LogQL:

- `job="docker"`
- `container`
- `image`
- `compose_service`

Contoh query di Grafana Explore:

```logql
{job="docker"}
{job="docker", container="grafana"}
{compose_service="prometheus"} |= "error"
```

### `ansible/roles/monitoring_stack/templates/prometheus.yml.j2`

Target scrape Prometheus:

```yaml
global:
  scrape_interval: {{ prometheus_scrape_interval }}
  evaluation_interval: {{ prometheus_evaluation_interval }}

rule_files:
  - /etc/prometheus/alert_rules/*.yml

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

Nilai `prometheus_scrape_interval` dan `prometheus_evaluation_interval` berasal dari `inventory/group_vars/all.yml` dan bisa dioverride per env. Default lab saat ini `15s` agar tetap responsif tanpa membuat scrape, evaluasi alert, dan storage Prometheus terlalu agresif.

### `ansible/roles/monitoring_stack/templates/alert_rules/infra-lab.rules.yml.j2`

Template ini membuat Prometheus native alert rules tanpa Alertmanager. Prometheus hanya mengevaluasi rule dan menampilkan state `inactive`, `pending`, atau `firing` di UI/API.

Rule basic:

- `PrometheusTargetDown`
- `PrometheusConfigReloadFailed`
- `NodeHighCPUUsage`
- `NodeHighMemoryUsage`
- `NodeRootDiskAlmostFull`
- `NodeFilesystemReadonly`
- `CAdvisorContainerMissing`
- `MonitoringContainerMissing`
- `PortainerAgentMissing`
- `ContainerHighMemoryUsage`
- `ContainerHighCPUUsage`
- `ContainerOOMKilled`

File hasil render:

```text
/opt/monitoring/alert_rules/infra-lab.rules.yml
```

Cek state alert setelah deploy:

```bash
curl http://<public-ip>:9090/api/v1/rules
curl http://<public-ip>:9090/api/v1/alerts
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
