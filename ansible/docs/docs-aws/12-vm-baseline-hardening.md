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

Default global di `group_vars/all.yml` adalah enabled dan auto reboot `false`. Environment file tetap menulis decision eksplisit:

| Env | `unattended_upgrades_enabled` | `unattended_upgrades_auto_reboot` |
|---|---:|---:|
| `dev` | `true` | `true` |
| `qa` | `true` | `false` |
| `prod` | `true` | `false` |

`dev` boleh auto reboot untuk lab. `qa` dan `prod` tetap butuh reboot manual/terjadwal.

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
swap_size_mb: 512
swap_swappiness: 10
```

Fungsi:

- membuat swapfile 512 MiB secara default, lalu bisa dioverride per environment
- set permission `0600`
- format dan enable swap
- persist swap di `/etc/fstab`
- set `vm.swappiness`

Swap membantu instance kecil seperti `t3.micro` menjalankan Docker dan monitoring stack lebih stabil.

`swap_file_path` dan `swap_swappiness` hanya ditulis di `group_vars/all.yml` sebagai default global agar tidak redundant di setiap env. Environment file hanya menulis decision yang ingin ditegaskan:

| Env | `swap_enabled` | `swap_size_mb` | Default yang diwarisi |
|---|---:|---:|---|
| `dev` | `true` | `1024` | `swap_file_path`, `swap_swappiness` |
| `qa` | `true` | `1024` | `swap_file_path`, `swap_swappiness` |
| `prod` | `true` | `2048` | `swap_file_path`, `swap_swappiness` |

## NVM per environment

`install_nvm_lts` default global tetap `false`, lalu setiap environment menulis decision eksplisit:

| Env | `install_nvm_lts` |
|---|---:|
| `dev` | `true` |
| `qa` | `true` |
| `prod` | `true` |

Pattern ini membuat env behavior mudah dipelajari tanpa mengubah role/playbook.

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
