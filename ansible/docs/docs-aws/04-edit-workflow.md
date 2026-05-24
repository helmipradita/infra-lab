# 04 - Edit Workflow

## Workflow umum edit Ansible

```mermaid
flowchart LR
    E["Edit file"] --> L["ansible-playbook --syntax-check"]
    L --> C["ansible-playbook --check"]
    C --> R["ansible-playbook run"]
```

## Kalau ubah apa, edit file mana?

### 1) Tambah / ganti IP server

Edit: `inventory/hosts`.

Jika belum ada, buat dari template:

```bash
cp inventory/hosts.example inventory/hosts
```

Contoh:
```ini
[dev]
54.123.45.67
54.123.45.68
```

IP di `inventory/hosts` dipakai untuk dua hal: target SSH Ansible dan host routing Traefik mode IP/path via `inventory_hostname`. Jadi setelah Terraform apply, cukup update file ini saja.

### 2) Ganti SSH user atau private key

Edit: `inventory/hosts` bagian `[ec2:vars]`

Contoh:
```ini
[ec2:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/your-aws-key-pair
```

### 3) Enable / disable NVM per env

Edit: `inventory/group_vars/<env>.yml`

Contoh untuk dev:
```yaml
---
install_nvm_lts: true
```

Contoh untuk prod:
```yaml
---
install_nvm_lts: false
```

### 4) Tambah role baru

Urutan edit:
1. Buat folder `roles/<role_name>/tasks/main.yml`
2. Tambah role di `site.yml`

Contoh:
```yaml
roles:
  - role: docker
  - role: compose
  - role: nvm_lts
    when: install_nvm_lts | bool
```

### 5) Ubah step install Docker / Compose / NVM

Edit:
- Docker: `roles/docker/tasks/main.yml`
- Compose: `roles/compose/tasks/main.yml`
- NVM LTS: `roles/nvm_lts/tasks/main.yml`

## Checklist sebelum run

Dari folder `ansible/`:

```bash
ansible-playbook site.yml --syntax-check
ansible-playbook site.yml --limit dev --check
ansible-playbook site.yml --limit dev
```

## Catatan tentang `--check`

`--check` adalah dry-run Ansible, tapi tidak semua module/task bisa memprediksi perubahan dengan sempurna. Untuk bootstrap package seperti Docker, hasil terbaik tetap dari run normal setelah syntax check aman.
