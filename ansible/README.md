# Ansible

Folder ini berisi automation untuk bootstrap EC2 setelah infrastruktur dibuat oleh Terraform.

## Fungsi utama

Ansible dipakai untuk masuk ke EC2 via SSH lalu menyiapkan runtime aplikasi.

Current setup:
- Install Docker Engine
- Install Docker Compose plugin
- Add user `ubuntu` ke group `docker`
- Optional install NVM + Node.js LTS per environment

## Flow Terraform ke Ansible

```mermaid
flowchart LR
    T["Terraform\ncreate EC2"] --> O["terraform output public_ips"]
    O --> H["ansible/inventory/hosts\ntempel IP lokal"]
    H --> P["ansible/site.yml\nmain playbook"]
    P --> D["roles/docker\ninstall Docker"]
    P --> C["roles/compose\ninstall Compose"]
    P --> N["roles/nvm_lts\noptional Node LTS"]
    D --> EC2["EC2 ready for\nDocker workloads"]
    C --> EC2
    N --> EC2
```

## Struktur singkat

```text
ansible/
├── ansible.cfg              # konfigurasi default Ansible untuk project ini
├── site.yml                 # playbook utama
├── inventory/
│   ├── hosts.example        # template inventory yang dicommit
│   ├── hosts                # inventory lokal berisi IP asli, gitignored
│   └── group_vars/          # variabel per group/env
├── roles/                   # task automation yang bisa dipakai ulang
└── docs/                    # dokumentasi detail
```

## Multi-env model

Ansible tidak punya workspace seperti Terraform. Di folder ini env dipisah dengan inventory group:

```mermaid
flowchart TB
    EC2["ec2 parent group"] --> DEV["dev"]
    EC2 --> QA["qa"]
    EC2 --> PROD["prod"]

    DEV --> DV["group_vars/dev.yml"]
    QA --> QV["group_vars/qa.yml"]
    PROD --> PV["group_vars/prod.yml"]
```

Inventory pattern:

```ini
[dev]
# tempel IP dev

[qa]
# tempel IP qa

[prod]
# tempel IP prod

[ec2:children]
dev
qa
prod
```

## Cara pakai cepat

Ambil IP dari Terraform:

```bash
cd ../terraform
terraform workspace select dev
terraform output public_ips
```

Buat inventory lokal jika belum ada:

```bash
cp inventory/hosts.example inventory/hosts
```

Tempel IP ke:

```text
ansible/inventory/hosts
```

Run Ansible:

```bash
cd ../ansible
ansible-playbook site.yml --limit dev
```

## Use case umum

### Bootstrap dev server

```bash
ansible-playbook site.yml --limit dev
```

### Bootstrap QA server

```bash
ansible-playbook site.yml --limit qa
```

### Bootstrap prod server

```bash
ansible-playbook site.yml --limit prod
```

### Cek koneksi SSH semua EC2

```bash
ansible ec2 -m ping
```

### Cek syntax playbook

```bash
ansible-playbook site.yml --syntax-check
```

## File penting

- `ansible.cfg` — config default Ansible
- `site.yml` — playbook utama yang memanggil roles
- `inventory/hosts.example` — template inventory yang aman dicommit
- `inventory/hosts` — inventory lokal berisi IP asli, di-ignore git
- `inventory/group_vars/*.yml` — variable default/per-env
- `roles/docker/tasks/main.yml` — install Docker Engine
- `roles/compose/tasks/main.yml` — install Docker Compose plugin
- `roles/nvm_lts/tasks/main.yml` — install NVM + Node.js LTS

## Dokumentasi detail

Mulai dari:

```text
docs/README.md
```

Urutan baca detail:

1. [docs/00-overview.md](docs/00-overview.md)
2. [docs/01-file-order-and-reading-flow.md](docs/01-file-order-and-reading-flow.md)
3. [docs/02-folder-structure.md](docs/02-folder-structure.md)
4. [docs/03-inventory-and-group-vars.md](docs/03-inventory-and-group-vars.md)
5. [docs/04-edit-workflow.md](docs/04-edit-workflow.md)
6. [docs/05-docker-and-compose-role.md](docs/05-docker-and-compose-role.md)
7. [docs/06-nvm-lts-role.md](docs/06-nvm-lts-role.md)
8. [docs/07-runbook-from-terraform-output.md](docs/07-runbook-from-terraform-output.md)
9. [docs/08-ansible-enhancement-checklist.md](docs/08-ansible-enhancement-checklist.md)
10. [docs/09-traefik-reverse-proxy.md](docs/09-traefik-reverse-proxy.md)
11. [docs/10-port-forwarding-vs-reverse-proxy.md](docs/10-port-forwarding-vs-reverse-proxy.md)
12. [docs/11-playbooks-roles-and-jinja-templates.md](docs/11-playbooks-roles-and-jinja-templates.md)
