# 11 - Prometheus dan Grafana Alerting Plan

Setup alerting basic tidak terlalu susah karena stack saat ini sudah punya fondasi: Prometheus, Grafana, cAdvisor, dan node-exporter.

Bagian yang lebih sulit biasanya bukan setup teknis, tapi menentukan threshold yang masuk akal, mengurangi alert noise, menentukan severity, dan mengatur routing notifikasi.

## Tech stack alerting

1. Prometheus
   - Sumber metrics.
   - Query alert memakai PromQL.
   - Cocok untuk container down, CPU tinggi, memory tinggi, dan target scrape down.

2. Grafana Unified Alerting
   - Tempat membuat alert rule.
   - Bisa evaluate query Prometheus secara berkala.
   - Cukup untuk mulai di lab ini.

3. Contact Points
   - Tujuan notifikasi alert.
   - Bisa email, Telegram, Discord, Slack, webhook, dan integrasi lain.

4. Notification Policies
   - Mengatur routing, grouping, mute timing, dan pengiriman alert.
   - Contoh: severity critical dikirim ke Telegram, warning cukup dicatat dulu.

5. Alertmanager optional
   - Dipakai untuk routing, silencing, grouping, dan dedup yang lebih advanced.
   - Belum wajib untuk lab awal.

6. Loki alerting optional
   - Dipakai nanti kalau ingin alert dari log.
   - Contoh: error log naik drastis atau container terus spam error.

## Rekomendasi awal

Untuk belajar bentuk alert state Prometheus, mulai dari Prometheus native alert rules tanpa Alertmanager dulu.

Alert awal yang cocok:

- Prometheus target down
- Container hilang/down
- CPU container tinggi
- Memory container tinggi
- Disk/root filesystem hampir penuh
- Prometheus/cAdvisor/node-exporter tidak bisa discrape

## Prometheus native alert rules

Prometheus native alert rules dipakai untuk melihat state alert langsung di Prometheus:

```text
inactive -> pending -> firing -> resolved
```

```mermaid
stateDiagram-v2
    [*] --> inactive
    inactive --> pending: expr match
    pending --> firing: match lebih lama dari for
    pending --> inactive: expr normal lagi sebelum for
    firing --> inactive: expr normal lagi
```

Di setup ini Prometheus hanya evaluate rule dan menampilkan state lewat UI/API. Belum ada notifikasi Telegram/email karena Alertmanager belum dipasang.

File rule dirender ke:

```text
/opt/monitoring/alert_rules/infra-lab.rules.yml
```

Prometheus membaca rule dari:

```yaml
rule_files:
  - /etc/prometheus/alert_rules/*.yml
```

Rule basic:

- `PrometheusTargetDown` untuk target scrape `up == 0`
- `PrometheusConfigReloadFailed` untuk reload config Prometheus gagal
- `NodeHighCPUUsage` dari metric node-exporter
- `NodeHighMemoryUsage` dari metric node-exporter
- `NodeRootDiskAlmostFull` dari metric node-exporter
- `NodeFilesystemReadonly` dari metric node-exporter
- `CAdvisorContainerMissing` dari metric cAdvisor
- `MonitoringContainerMissing` untuk container monitoring utama
- `PortainerAgentMissing` untuk Portainer Agent
- `ContainerHighMemoryUsage` dari metric cAdvisor
- `ContainerHighCPUUsage` dari metric cAdvisor
- `ContainerOOMKilled` dari metric cAdvisor jika metric tersedia

Cek rules dan alert state:

```bash
curl http://<public-ip>:9090/api/v1/rules
curl http://<public-ip>:9090/api/v1/alerts
```

Atau buka UI:

```text
http://<public-ip>:9090/rules
http://<public-ip>:9090/alerts
```

## Notifikasi nanti

Untuk kirim Telegram/email ada dua jalur:

1. Prometheus rules -> Alertmanager -> receiver Telegram/email/webhook
2. Grafana-managed alerts -> Contact Points -> Telegram/email/webhook

## Catatan

Basic alerting mudah dibuat. Production-quality alerting lebih tricky karena butuh tuning noise, threshold, severity, retention metrics/logs, dan routing notifikasi.
