# 09 - Direct Service Access

## Model akses saat ini

Stack aplikasi lab diekspos langsung lewat port masing-masing di EC2. Portainer Server UI tidak dipasang di EC2 target; EC2 hanya menjalankan Portainer Agent untuk dikelola dari Portainer Server central di device local.

```mermaid
flowchart LR
    Local["Local device\nPortainer Server"] --> Agent["Portainer Agent :9001"]
    Browser[Browser / Terminal] --> Grafana["Grafana :3000"]
    Browser --> Prometheus["Prometheus :9090"]

    Prometheus --> NodeExporter["node-exporter :9100\ninternal Docker network"]
    Prometheus --> CAdvisor["cAdvisor :8080\ninternal Docker network"]
    Grafana --> Loki["Loki :3100\ninternal Docker network"]
    Alloy["Alloy\nDocker logs collector"] --> Loki
```

## URL akses

Ganti `<public-ip>` dengan IP dari `terraform output public_ips`.

```text
http://<public-ip>:9001   # Portainer Agent, dipakai oleh Portainer Server central
http://<public-ip>:3000   # Grafana
http://<public-ip>:9090   # Prometheus
```

Loki dan Alloy tidak punya URL publik. Grafana mengakses Loki lewat Docker network internal di `http://loki:3100`.

## Urutan deploy

```bash
ansible-playbook site.yml --limit dev
ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## Portainer Agent

Portainer Agent bukan UI browser. Setelah agent jalan, buka Portainer Server di device local lalu tambah environment baru dengan mode Agent:

```text
Endpoint: <public-ip>:9001
```

Untuk dev lab, port `9001` sementara boleh dibuka dari `0.0.0.0/0`. Untuk qa/prod, sebaiknya dibatasi ke public IP device/server central Portainer.

## Prometheus targets

Prometheus scrape target saat ini:

- `prometheus:9090`
- `node-exporter:9100`
- `cadvisor:8080`

Logs container dikirim oleh Alloy ke Loki internal:

- `alloy` membaca Docker logs dari Docker socket
- `loki:3100` menerima logs dari Alloy

Cek target dan alerting dari browser:

```text
http://<public-ip>:9090/targets
http://<public-ip>:9090/rules
http://<public-ip>:9090/alerts
```

Semua target normal harus `UP`. Prometheus native alert rules muncul di `/rules`, sedangkan state `inactive`, `pending`, dan `firing` muncul di `/alerts`.

## Grafana

Grafana diprovision otomatis dengan datasource Prometheus, datasource Loki, dan dashboard cAdvisor Docker Insights saat playbook monitoring dijalankan.

```mermaid
flowchart LR
    Grafana["Grafana :3000"] --> PromDS["Datasource\nPrometheus"]
    Grafana --> LokiDS["Datasource\nLoki"]
    Grafana --> Dash["Dashboard\ncAdvisor Docker Insights"]
    Dash --> PromDS
    PromDS --> Prometheus["prometheus:9090\ninternal Docker network"]
    Prometheus --> NodeExporter["node-exporter:9100"]
    Prometheus --> CAdvisor["cadvisor:8080"]
    LokiDS --> Loki["loki:3100\ninternal Docker network"]
    Alloy["alloy\nDocker logs collector"] --> Loki
```

File provisioning dirender ke server:

```text
/opt/monitoring/prometheus.yml
/opt/monitoring/alert_rules/infra-lab.rules.yml
/opt/monitoring/provisioning/datasources/datasources.yml
/opt/monitoring/provisioning/dashboards/cadvisor.yml
/opt/monitoring/provisioning/dashboards/cadvisor-dashboard.json
/opt/monitoring/loki.yml
/opt/monitoring/alloy.config.alloy
```

Datasource yang muncul di Grafana:

```text
Name: Prometheus
UID: prometheus
URL: http://prometheus:9090
Default: true

Name: Loki
UID: loki
URL: http://loki:3100
Default: false
```

Contoh query logs di Grafana Explore:

```logql
{job="docker"}
{job="docker", container="grafana"}
{compose_service="prometheus"} |= "error"
```

Dashboard yang muncul di Grafana:

```text
Title: cAdvisor Docker Insights
UID: cadvisor-docker-insights
```

Memory panel memakai `container_memory_working_set_bytes` tanpa `rate()` karena memory adalah gauge, bukan counter.
