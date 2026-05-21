# 09 - Multi-Provider Transition dan Portabilitas Ansible

## Kondisi saat ini

Folder Terraform saat ini masih fokus ke provider AWS.

Struktur saat ini:

```text
terraform/
├── main.tf
├── variables.tf
├── outputs.tf
├── envs/
│   ├── dev.tfvars
│   ├── qa.tfvars
│   └── prod.tfvars
└── docs/
```

Resource saat ini AWS-specific:

```hcl
provider "aws" {}
resource "aws_instance" "basic_ec2" {}
resource "aws_security_group" "web_ssh" {}
resource "aws_eip" {}
```

## Jika nanti tambah DigitalOcean / GCP / Azure / Proxmox

Saran struktur paling enak adalah pisahkan per provider.

Contoh:

```text
terraform/
├── aws/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── envs/
│   │   ├── dev.tfvars
│   │   ├── qa.tfvars
│   │   └── prod.tfvars
│   └── docs/
├── digitalocean/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── envs/
│   └── docs/
├── gcp/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── envs/
│   └── docs/
├── azure/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── envs/
│   └── docs/
└── proxmox/
    ├── main.tf
    ├── variables.tf
    ├── outputs.tf
    ├── envs/
    └── docs/
```

## Kenapa dipisah per provider?

Karena resource tiap provider berbeda total.

AWS:

```hcl
aws_instance
aws_security_group
aws_eip
```

DigitalOcean:

```hcl
digitalocean_droplet
digitalocean_firewall
```

GCP:

```hcl
google_compute_instance
google_compute_firewall
```

Azure:

```hcl
azurerm_linux_virtual_machine
azurerm_network_security_group
```

Proxmox:

```hcl
proxmox_virtual_environment_vm
```

Kalau semua dipaksa dalam satu `main.tf`, file akan penuh conditional dan susah dibaca.

## Alternatif advanced: modules

Kalau project makin besar, struktur bisa dibuat seperti ini:

```text
terraform/
├── providers/
│   ├── aws/
│   ├── digitalocean/
│   ├── gcp/
│   ├── azure/
│   └── proxmox/
└── modules/
    ├── docker-host/
    ├── network/
    └── firewall/
```

Tapi untuk tahap lab/learning saat ini, struktur per provider lebih jelas dan lebih mudah dibaca.

## Terraform bebas provider, tapi implementasinya tetap provider-specific

Secara konsep, Terraform bebas provider.

Konsep VM/server biasanya sama:

```text
buat VM
buka port SSH/HTTP/HTTPS
output IP
```

Tapi implementasi resource Terraform berbeda per provider.

Kesimpulan:

```text
Terraform = konsep sama, implementasi provider beda
```

## Posisi Ansible

Ansible jauh lebih tidak bergantung ke cloud provider.

Ansible mostly peduli ke:

```text
IP / hostname
SSH user
SSH key
OS
package manager
```

Jadi Terraform bisa membuat server di:

- AWS
- DigitalOcean
- Azure
- GCP
- Proxmox

Selama hasil akhirnya:

```text
ada IP
bisa SSH
OS Ubuntu/Debian/Linux lain
user bisa sudo
```

maka Ansible role yang sama bisa tetap dipakai.

Role Docker saat ini bergantung ke:

```text
Ubuntu/Debian apt
systemd
user ubuntu
```

Bukan bergantung ke AWS.

## Hal yang perlu dibuat portable di Ansible

Saat ini inventory memakai asumsi:

```ini
ansible_user=ubuntu
```

Ini cocok untuk Ubuntu AWS, tapi bisa beda di provider lain.

Contoh umum:

```text
AWS Ubuntu          -> ubuntu
Debian              -> debian
CentOS/Rocky        -> rocky, centos, atau ec2-user
DigitalOcean Ubuntu -> root atau user custom
Azure Ubuntu        -> user custom saat create VM
Proxmox template    -> tergantung cloud-init user
```

Jadi nanti inventory bisa dibuat seperti ini:

```ini
[aws_dev]
54.x.x.x ansible_user=ubuntu

[do_dev]
167.x.x.x ansible_user=root

[proxmox_dev]
192.168.1.10 ansible_user=ubuntu
```

Atau memakai group vars:

```text
inventory/group_vars/aws.yml
inventory/group_vars/digitalocean.yml
inventory/group_vars/proxmox.yml
```

## Struktur Ansible jika multi-provider

Ansible bisa tetap satu folder karena fokusnya bootstrap server, bukan provision cloud provider.

Contoh:

```text
ansible/
├── inventory/
│   ├── hosts.example
│   ├── hosts
│   └── group_vars/
│       ├── all.yml
│       ├── dev.yml
│       ├── qa.yml
│       ├── prod.yml
│       ├── aws.yml
│       ├── digitalocean.yml
│       ├── gcp.yml
│       ├── azure.yml
│       └── proxmox.yml
├── roles/
│   ├── docker/
│   ├── compose/
│   └── nvm_lts/
└── site.yml
```

Inventory contoh:

```ini
[aws_dev]
54.x.x.x

[do_dev]
167.x.x.x

[proxmox_dev]
192.168.1.20

[dev:children]
aws_dev
do_dev
proxmox_dev

[aws:children]
aws_dev

[digitalocean:children]
do_dev

[proxmox:children]
proxmox_dev

[linux_docker_hosts:children]
dev
```

Lalu `site.yml` bisa target group umum:

```yaml
hosts: linux_docker_hosts
```

Dengan ini, Ansible tetap reusable walaupun Terraform provider berbeda-beda.

## Rekomendasi untuk repo ini

Untuk sekarang:

```text
terraform/ = AWS dulu
ansible/   = generic Linux bootstrap
```

Kalau nanti tambah provider, transisi paling clean:

```text
terraform/
├── aws/
├── digitalocean/
├── gcp/
├── azure/
└── proxmox/
```

Ansible tetap:

```text
ansible/
```

Karena Ansible fokus ke server setelah jadi, bukan ke cloud provider-nya.

## Summary singkat

```text
Terraform = provider-specific
Ansible   = mostly OS-specific
```

Artinya:

- Terraform berubah banyak ketika provider berubah.
- Ansible bisa tetap sama selama OS, SSH, user, dan package manager cocok.
- Provider hanya menentukan dari mana IP/server berasal.
- Ansible menjalankan setup di dalam server setelah server bisa diakses.
