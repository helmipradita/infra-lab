# 08 - Checklist Pengembangan Ansible

Checklist ide pengembangan berikutnya.

## Peta area enhancement

```mermaid
flowchart TB
    Checklist["Ansible Enhancement"]
    Checklist --> Inventory["Inventory\nhost aliases, app groups"]
    Checklist --> Bootstrap["Bootstrap server\nhardening, timezone, swap"]
    Checklist --> Workload["Docker workload\n.env, systemd, log rotation"]
    Checklist --> Validasi["Validasi\nansible-lint, smoke test"]
    Checklist --> Security["Keamanan\nVault, no secrets"]
```

## Inventory

- [ ] Pisah inventory per env jika nanti IP makin banyak
- [ ] Tambah host alias agar output Ansible lebih mudah dibaca
- [ ] Tambah group khusus per aplikasi jika satu env punya banyak role app

## Bootstrap server

- [x] Tambah hardening keamanan dasar via `ssh_hardening`
- [x] Tambah timezone setup via `os_baseline`
- [x] Tambah swap file untuk instance kecil via `swap`
- [x] Tambah package umum (`git`, `unzip`, `jq`, dll) via `os_baseline`
- [x] Tambah unattended security upgrades via `unattended_upgrades`

## Workload Docker

- [ ] Tambah role deploy aplikasi Docker Compose
- [ ] Tambah template `.env` non-secret per aplikasi
- [ ] Tambah systemd service untuk compose project jika aplikasi perlu auto-start
- [ ] Tambah log rotation Docker

## Validasi

- [ ] Tambah Ansible lint config jika project mulai besar
- [ ] Tambah smoke test setelah Docker terinstall
- [ ] Tambah check untuk versi Docker dan Compose minimum

## Keamanan

- [ ] Jangan taruh private key `.pem` di repo
- [ ] Jangan taruh secret aplikasi di inventory atau group_vars
- [ ] Gunakan Ansible Vault jika nanti perlu manage secret
