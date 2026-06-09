# 12 - VM Baseline Hardening

Dokumen ini menjelaskan baseline OS yang dijalankan oleh `ansible/site.yml` sebelum role Docker, Compose, dan NVM.

## Scope aktif

Role baseline yang aktif:

- `os_baseline`
- `unattended_upgrades`
- `ssh_hardening`
- `swap`

Item yang tidak masuk scope:

- UFW
- Alertmanager
- reverse proxy
- TLS automation
- CloudWatch Agent
- backup/snapshot automation
- AWS SSM Agent

## Alur `site.yml`

```mermaid
flowchart TB
    EC2["Fresh Ubuntu EC2"] --> OS["os_baseline\npackages, timezone, time sync"]
    OS --> Upgrades["unattended_upgrades\nsecurity updates"]
    Upgrades --> SSH["ssh_hardening\nno password/root login"]
    SSH --> Swap["swap\n/swapfile"]
    Swap --> Docker["docker"]
    Docker --> Compose["compose"]
    Compose --> NVM["nvm_lts optional"]
```

## `os_baseline`

Source:

```text
ansible/roles/os_baseline/tasks/main.yml
```

Variable:

```yaml
os_baseline_timezone: "Asia/Jakarta"
os_baseline_packages:
  - curl
  - wget
  - git
  - unzip
  - jq
  - htop
  - ca-certificates
  - gnupg
  - lsof
  - iproute2
  - net-tools
```

Fungsi:

- update apt cache
- install package dasar untuk operasi dan debugging
- set timezone
- enable `systemd-timesyncd`

## `unattended_upgrades`

Source:

```text
ansible/roles/unattended_upgrades/tasks/main.yml
ansible/roles/unattended_upgrades/templates/20auto-upgrades.j2
ansible/roles/unattended_upgrades/templates/50unattended-upgrades.j2
```

Variable:

```yaml
unattended_upgrades_enabled: true
unattended_upgrades_auto_reboot: false
unattended_upgrades_auto_reboot_time: "03:00"
```

Fungsi:

- install `unattended-upgrades`
- enable automatic security updates
- auto reboot default `false`, agar service tidak restart mendadak

`dev` override auto reboot menjadi `true`. `qa` dan `prod` tetap `false`.

## `ssh_hardening`

Source:

```text
ansible/roles/ssh_hardening/tasks/main.yml
ansible/roles/ssh_hardening/templates/99-hardening.conf.j2
ansible/roles/ssh_hardening/handlers/main.yml
```

Variable:

```yaml
ssh_password_authentication: false
ssh_permit_root_login: false
ssh_pubkey_authentication: true
```

Fungsi:

- deploy drop-in config ke `/etc/ssh/sshd_config.d/99-hardening.conf`
- disable SSH password login
- disable direct root login
- keep SSH public key login enabled
- validate config dengan `sshd -t`
- reload SSH service

Sebelum menjalankan role ini, pastikan login key-based ke host sudah berhasil.

## `swap`

Source:

```text
ansible/roles/swap/tasks/main.yml
```

Variable:

```yaml
swap_enabled: true
swap_file_path: /swapfile
swap_size_mb: 1024
swap_swappiness: 10
```

Fungsi:

- membuat swapfile 1 GiB secara default
- set permission `0600`
- format dan enable swap
- persist swap di `/etc/fstab`
- set `vm.swappiness`

Swap membantu instance kecil seperti `t3.micro` menjalankan Docker dan monitoring stack lebih stabil.

## Validasi

Syntax check:

```bash
make ansible-dev-syntax
```

Ping target:

```bash
make ansible-dev-ping
```

Bootstrap dev:

```bash
make ansible-dev-bootstrap
```
