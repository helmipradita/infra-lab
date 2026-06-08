# 11 - Grafana Alerting Plan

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

Mulai dari Grafana-managed alerts + Prometheus tanpa Alertmanager dulu.

Alert awal yang cocok:

- Prometheus target down
- Container hilang/down
- CPU container tinggi
- Memory container tinggi
- Disk/root filesystem hampir penuh
- Prometheus/cAdvisor/node-exporter tidak bisa discrape

## Catatan

Basic alerting mudah dibuat. Production-quality alerting lebih tricky karena butuh tuning noise, threshold, severity, dan routing notifikasi.
