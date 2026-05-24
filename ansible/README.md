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
│   ├── docker/              # install Docker Engine
│   ├── compose/             # install Docker Compose plugin
│   ├── nvm_lts/             # optional NVM + Node.js LTS
│   ├── traefik/             # reverse proxy
│   ├── portainer/           # Docker management UI
│   └── monitoring_stack/    # Grafana + Prometheus + Exporters
├── playbooks/               # playbook deploy app stacks
│   ├── deploy-traefik.yml
│   ├── deploy-portainer.yml
│   └── deploy-monitoring.yml
└── docs/                    # dokumentasi detail
    ├── README.md            # index keseluruhan
    ├── docs-aws/            # provider AWS
    │   ├── README.md        # overview + roles + playbooks
    │   ├── 00-11            # referensi konsep
    │   ├── dev/             # infra workspace dev
    │   ├── qa/              # infra workspace qa
    │   └── prod/            # infra workspace prod
    └── digitalocean/        # provider DigitalOcean (coming soon)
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

- `ansible.cfg` -- config default Ansible
- `site.yml` -- playbook utama yang memanggil roles
- `inventory/hosts.example` -- template inventory yang aman dicommit
- `inventory/hosts` -- inventory lokal berisi IP asli, di-ignore git
- `inventory/group_vars/*.yml` -- variable default/per-env
- `roles/docker/tasks/main.yml` -- install Docker Engine
- `roles/compose/tasks/main.yml` -- install Docker Compose plugin
- `roles/nvm_lts/tasks/main.yml` -- install NVM + Node.js LTS
- `roles/traefik/tasks/main.yml` -- deploy Traefik reverse proxy
- `roles/traefik/templates/docker-compose.yml.j2` -- template compose Traefik
- `roles/traefik/templates/dynamic.yml.j2` -- template dynamic config
- `roles/portainer/tasks/main.yml` -- deploy Portainer
- `roles/portainer/templates/docker-compose.yml.j2` -- template compose Portainer
- `roles/monitoring_stack/tasks/main.yml` -- deploy monitoring stack
- `roles/monitoring_stack/templates/docker-compose.yml.j2` -- template compose monitoring
- `roles/monitoring_stack/templates/prometheus.yml.j2` -- template config Prometheus
- `playbooks/deploy-traefik.yml` -- playbook deploy Traefik
- `playbooks/deploy-portainer.yml` -- playbook deploy Portainer
- `playbooks/deploy-monitoring.yml` -- playbook deploy monitoring stack

## Dokumentasi detail

Mulai dari:

```text
docs/README.md
```

Provider aktif:

- [docs/docs-aws/README.md](docs/docs-aws/README.md) -- overview provider AWS + roles + playbooks

Workspace infra:

- [docs/docs-aws/dev/README.md](docs/docs-aws/dev/README.md)
- [docs/docs-aws/qa/README.md](docs/docs-aws/qa/README.md)
- [docs/docs-aws/prod/README.md](docs/docs-aws/prod/README.md)

Referensi konsep:

1. [docs/docs-aws/00-ansible-overview.md](docs/docs-aws/00-ansible-overview.md)
2. [docs/docs-aws/01-file-order-and-reading-flow.md](docs/docs-aws/01-file-order-and-reading-flow.md)
3. [docs/docs-aws/02-folder-structure.md](docs/docs-aws/02-folder-structure.md)
4. [docs/docs-aws/03-inventory-and-group-vars.md](docs/docs-aws/03-inventory-and-group-vars.md)
5. [docs/docs-aws/04-edit-workflow.md](docs/docs-aws/04-edit-workflow.md)
6. [docs/docs-aws/05-docker-and-compose-role.md](docs/docs-aws/05-docker-and-compose-role.md)
7. [docs/docs-aws/06-nvm-lts-role.md](docs/docs-aws/06-nvm-lts-role.md)
8. [docs/docs-aws/07-runbook-from-terraform-output.md](docs/docs-aws/07-runbook-from-terraform-output.md)
9. [docs/docs-aws/08-ansible-enhancement-checklist.md](docs/docs-aws/08-ansible-enhancement-checklist.md)
10. [docs/docs-aws/09-traefik-reverse-proxy.md](docs/docs-aws/09-traefik-reverse-proxy.md)
11. [docs/docs-aws/10-port-forwarding-vs-reverse-proxy.md](docs/docs-aws/10-port-forwarding-vs-reverse-proxy.md)
12. [docs/docs-aws/11-playbooks-roles-and-jinja-templates.md](docs/docs-aws/11-playbooks-roles-and-jinja-templates.md)

Provider coming soon:

- [docs/digitalocean/README.md](docs/digitalocean/README.md)
