# 03 - Inventory dan Group Vars

## Ansible tidak punya workspace

Terraform punya workspace untuk pisah state:

```bash
terraform workspace select dev
```

Ansible tidak punya konsep workspace. Di project ini env dipisahkan memakai inventory group:

```ini
[dev]
# IP dev

[qa]
# IP qa

[prod]
# IP prod
```

## Pola inventory saat ini

Template dicommit di `inventory/hosts.example`, lalu dicopy ke `inventory/hosts` untuk IP asli lokal.

```bash
cp inventory/hosts.example inventory/hosts
```

`inventory/hosts`
```ini
[dev]
# tempel public IP dev dari output Terraform

[qa]
# tempel public IP qa dari output Terraform

[prod]
# tempel public IP prod dari output Terraform

[ec2:children]
dev
qa
prod

[ec2:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/your-aws-key-pair
```

## IP sebagai target SSH Ansible

IP yang kamu tempel di `inventory/hosts` dipakai sebagai target SSH Ansible.

Jadi setelah `terraform apply`, cukup update `inventory/hosts`. Tidak perlu copy IP lagi ke `group_vars/dev.yml`.

Selama inventory memakai raw IP seperti ini:

```ini
[dev]
54.123.45.67
```

Ansible otomatis membuat:

```text
inventory_hostname = 54.123.45.67
```

## Kenapa ada `[ec2:children]`?

`site.yml` memakai:

```yaml
hosts: ec2
```

Supaya playbook bisa target semua env, group `ec2` dibuat sebagai parent dari `dev`, `qa`, dan `prod`.

```mermaid
flowchart TB
    EC2[ec2] --> DEV[dev]
    EC2 --> QA[qa]
    EC2 --> PROD[prod]
```

## Cara group_vars kebaca

Ansible otomatis membaca file vars berdasarkan nama group.

```text
inventory/group_vars/dev.yml  -> host di group [dev]
inventory/group_vars/qa.yml   -> host di group [qa]
inventory/group_vars/prod.yml -> host di group [prod]
inventory/group_vars/all.yml  -> semua host
```

Contoh:

`inventory/group_vars/all.yml`
```yaml
---
install_nvm_lts: false
swap_enabled: true
swap_size_mb: 512
prometheus_scrape_interval: "15s"
```

`inventory/group_vars/dev.yml`
```yaml
---
install_nvm_lts: true
unattended_upgrades_auto_reboot: true
swap_size_mb: 1024
```

Hasilnya:
- Host `dev` install NVM LTS
- Host `dev` auto reboot untuk unattended upgrades
- Host `dev` memakai swap 1024 MiB
- Host lain tetap mewarisi default global kecuali ada override masing-masing

## Kategori variable global

`inventory/group_vars/all.yml` adalah source of truth untuk default lintas env.

| Kategori | Variable | Fungsi |
|---|---|---|
| OS baseline | `os_baseline_timezone`, `os_baseline_packages` | Timezone, package utilitas, dan debugging tools |
| Security update | `unattended_upgrades_enabled`, `unattended_upgrades_auto_reboot`, `unattended_upgrades_auto_reboot_time` | Automatic security update dan policy reboot |
| SSH hardening | `ssh_password_authentication`, `ssh_permit_root_login`, `ssh_pubkey_authentication` | Drop-in config SSH key-based |
| Swap fallback | `swap_enabled`, `swap_file_path`, `swap_size_mb`, `swap_swappiness` | Swapfile untuk instance kecil |
| Docker | `docker_apt_arch` | Architecture repository Docker APT |
| NVM | `install_nvm_lts`, `nvm_version`, `node_lts_alias` | Install Node.js LTS via NVM jika env mengaktifkan |
| Prometheus | `prometheus_scrape_interval`, `prometheus_evaluation_interval`, `prometheus_alert_*` | Scrape, evaluasi, threshold, dan durasi alert |
| Retention/logs | `prometheus_retention_*`, `loki_retention_period`, `docker_log_*` | Batas storage metrics/logs dan Docker json-file logs |
| Compose limits | `docker_compose_resource_limits_enabled`, `docker_compose_resource_limits` | `mem_limit` dan `cpus` per service |

```mermaid
flowchart LR
    Vars["group_vars/all.yml"] --> Baseline["OS + security + swap"]
    Vars --> Runtime["Docker + NVM"]
    Vars --> Monitoring["Prometheus + Loki + logs"]
    Vars --> Limits["Compose resource limits"]
```

## Resource limit Docker Compose

Resource limit container juga dikontrol dari `group_vars`, bukan hardcoded di role defaults.

Default global ada di `inventory/group_vars/all.yml`:

```yaml
docker_compose_resource_limits_enabled: true

docker_compose_resource_limits:
  grafana:
    mem_limit: "1g"
    cpus: "1.00"
  prometheus:
    mem_limit: "512m"
    cpus: "0.75"
```

Jika instance size berubah, override full map di env terkait. Contoh untuk dev yang pindah ke instance 8 GiB RAM:

```yaml
# inventory/group_vars/dev.yml
docker_compose_resource_limits:
  grafana:
    mem_limit: "2g"
    cpus: "1.00"
  prometheus:
    mem_limit: "1g"
    cpus: "1.00"
  loki:
    mem_limit: "1g"
    cpus: "1.00"
  alloy:
    mem_limit: "384m"
    cpus: "0.50"
  cadvisor:
    mem_limit: "384m"
    cpus: "0.50"
  node-exporter:
    mem_limit: "128m"
    cpus: "0.25"
  portainer-agent:
    mem_limit: "128m"
    cpus: "0.25"
```

Kalau ingin mematikan limit untuk env tertentu:

```yaml
docker_compose_resource_limits_enabled: false
```

## Jalankan per env

```bash
ansible-playbook site.yml --limit dev
ansible-playbook site.yml --limit qa
ansible-playbook site.yml --limit prod
```

## Jalankan semua env

```bash
ansible-playbook site.yml
```

Hati-hati: command ini menargetkan semua host yang masuk group `ec2`.
