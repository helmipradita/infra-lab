# 00 - Overview

## Fungsi Ansible di project ini

Terraform dipakai untuk membuat infrastruktur AWS. Setelah EC2 jadi, Ansible dipakai untuk bootstrap isi server.

Current bootstrap target:
- Install OS baseline packages, timezone, dan time sync
- Enable unattended security updates
- Harden SSH agar tetap key-based dan menolak password/root login
- Setup swap fallback jika `swap_enabled=true`
- Install Docker Engine
- Install Docker Compose plugin
- Add user `ubuntu` ke group `docker`
- Optional install NVM + Node.js LTS untuk user `ubuntu`

## Hubungan Terraform dan Ansible

```mermaid
flowchart LR
    T["Terraform\ncreate EC2"] --> O["terraform output public_ips"]
    O --> I["ansible/inventory/hosts\ntempel IP lokal"]
    I --> A["Ansible playbook\nsite.yml"]
    A --> Base["OS baseline\nupdates + SSH + swap"]
    Base --> Runtime["Docker + Compose\noptional NVM"]
    Runtime --> E["EC2 siap menjalankan\nDocker Compose workloads"]
```

## SSH default

Ansible connect ke EC2 dengan:

```ini
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/your-aws-key-pair
```

Nilai template ada di `inventory/hosts.example`, lalu dipakai secara lokal di `inventory/hosts` pada section `[ec2:vars]`.

## Catatan penting

- Ansible tidak punya `workspace` seperti Terraform.
- Multi-env Ansible di project ini memakai inventory group: `[dev]`, `[qa]`, `[prod]`.
- `group_vars/dev.yml` hanya kebaca untuk host yang masuk group `[dev]`.
- IP tetap dicopy manual dari output Terraform supaya tidak perlu script tambahan.
- Detail baseline OS, unattended upgrades, SSH hardening, swap, dan NVM per-env ada di [12-vm-baseline-hardening.md](12-vm-baseline-hardening.md).
