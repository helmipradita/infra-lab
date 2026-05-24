# 07 - Runbook From Terraform Output

## Goal

Ambil public IP dari Terraform, paste ke inventory Ansible, lalu jalankan bootstrap.

## Flow runbook

```mermaid
sequenceDiagram
    participant TF as Terraform
    participant User
    participant INV as inventory/hosts
    participant ANS as Ansible
    participant EC2

    User->>TF: terraform output public_ips
    TF-->>User: list public IP
    User->>INV: paste IP ke group dev/qa/prod
    User->>ANS: ansible ping / syntax-check
    ANS->>EC2: SSH ke host
    User->>ANS: ansible-playbook site.yml --limit <env>
    ANS->>EC2: bootstrap Docker + Compose + optional NVM
```

## 1) Ambil IP dari Terraform

Dari folder `terraform/`:

```bash
terraform workspace select dev
terraform output public_ips
```

Contoh output:

```text
[
  "54.123.45.67",
  "54.123.45.68",
]
```

## 2) Tempel IP ke inventory Ansible

Jika `inventory/hosts` belum ada, buat dari template:

```bash
cd ../ansible
cp inventory/hosts.example inventory/hosts
```

Edit:

```text
ansible/inventory/hosts
```

Tempel ke group env yang sesuai:

```ini
[dev]
54.123.45.67
54.123.45.68
```

File ini adalah satu-satunya tempat update IP manual. IP di sini dipakai untuk SSH Ansible dan routing Traefik mode IP/path via `inventory_hostname`.

Untuk QA:

```bash
cd terraform
terraform workspace select qa
terraform output public_ips
```

Tempel ke:

```ini
[qa]
<public_ip_qa>
```

Untuk prod:

```bash
cd terraform
terraform workspace select prod
terraform output public_ips
```

Tempel ke:

```ini
[prod]
<public_ip_prod>
```

## 3) Pastikan private key permission aman

```bash
chmod 400 ~/.ssh/your-aws-key-pair
```

## 4) Test koneksi Ansible

Dari folder `ansible/`:

```bash
ansible dev -m ping
```

Atau untuk semua EC2:

```bash
ansible ec2 -m ping
```

## 5) Syntax check

```bash
ansible-playbook site.yml --syntax-check
```

## 6) Run bootstrap per env

Dev:

```bash
ansible-playbook site.yml --limit dev
```

QA:

```bash
ansible-playbook site.yml --limit qa
```

Prod:

```bash
ansible-playbook site.yml --limit prod
```

## 7) Run semua env

```bash
ansible-playbook site.yml
```

Hati-hati: ini menargetkan semua host di `[ec2:children]`.

## Troubleshooting cepat

### SSH gagal permission denied

Cek:
- IP sudah benar
- `ansible_user=ubuntu`
- private key path benar
- key permission `chmod 400`
- AWS Security Group buka port 22 dari IP kamu

### Host key berubah setelah recreate instance

Kalau EC2 direcreate dengan IP yang sama, SSH host key bisa berubah. Hapus entry lama dari `~/.ssh/known_hosts` untuk IP tersebut, lalu retry.

### Docker tanpa sudo belum bisa

User `ubuntu` baru ditambahkan ke group `docker`. Reconnect SSH session agar group membership aktif.
