# Infra Lab

Sandbox Infrastructure as Code multi-provider untuk Terraform, Ansible, Docker, dan monitoring stack.

Repo ini dipisah biar scalable:
- Root README = overview + index
- Root Makefile = shortcut Terraform dan Ansible
- Detail Terraform = `terraform/docs/`
- Detail Ansible = `ansible/docs/`
- Runtime bootstrap/deploy = `ansible/`

## Repo Structure (high level)

```text
infra-lab/
├── README.md
├── CLAUDE.md
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   ├── envs/
│   │   ├── dev.tfvars
│   │   ├── qa.tfvars
│   │   └── prod.tfvars
│   └── docs/
├── ansible/
│   ├── site.yml
│   ├── playbooks/
│   ├── roles/
│   │   ├── docker/
│   │   ├── compose/
│   │   ├── nvm_lts/
│   │   ├── portainer_agent/
│   │   └── monitoring_stack/
│   └── docs/
└── Makefile
```

## Terraform Docs

Masuk ke:
- [terraform/docs/README.md](terraform/docs/README.md)

Chapter lengkap ada di sana (flow file, workflow edit, scaling count, profile AWS, dsb).

## Quick Start Terraform via Makefile

Jalankan dari root repo agar workspace dan `tfvars` selalu terikat per env:

```bash
make terraform-fmt
make terraform-validate
make terraform-dev-plan
make terraform-dev-apply
```

Contoh env lain:

```bash
make terraform-qa-plan
make terraform-prod-plan
```

```mermaid
flowchart LR
    Make["make terraform-<env>-plan"] --> WS["workspace <env>"]
    WS --> Vars["envs/<env>.tfvars"]
    Vars --> Plan["terraform plan/apply"]
    Plan --> AWS["AWS_PROFILE=personal"]
```

Detail target Terraform Makefile ada di [terraform/docs/13-terraform-makefile-targets.md](terraform/docs/13-terraform-makefile-targets.md).

## Ansible Docs

Masuk ke:
- [ansible/README.md](ansible/README.md)
- [ansible/docs/README.md](ansible/docs/README.md)

Provider:
- [AWS](ansible/docs/docs-aws/README.md)
- [DigitalOcean (coming soon)](ansible/docs/digitalocean/README.md)

Referensi penting:
- [Direct service access](ansible/docs/docs-aws/09-direct-service-access.md)
- [Playbooks, roles, dan Jinja templates](ansible/docs/docs-aws/10-playbooks-roles-and-jinja-templates.md)
- [Grafana/Prometheus alerting plan](ansible/docs/docs-aws/11-grafana-alerting-plan.md)
- [VM baseline hardening](ansible/docs/docs-aws/12-vm-baseline-hardening.md)

## Quick Start Ansible via Makefile

Setelah Terraform membuat EC2 dan `ansible/inventory/hosts` berisi IP dev yang benar, jalankan shortcut dari root repo:

```bash
make ansible-dev-ping
make ansible-dev-syntax
make ansible-dev-deploy
```

Target `ansible-dev-deploy` menjalankan bootstrap host, monitoring stack, lalu Portainer Agent.

```mermaid
flowchart LR
    TF["terraform output\npublic/eip IP"] --> INV["update\nansible/inventory/hosts"]
    INV --> PING["make ansible-dev-ping"]
    PING --> SYNTAX["make ansible-dev-syntax"]
    SYNTAX --> DEPLOY["make ansible-dev-deploy"]
    DEPLOY --> BOOT["site.yml\nOS baseline + Docker\nCompose + NVM dev"]
    DEPLOY --> MON["deploy-monitoring.yml\nGrafana + Prometheus"]
    DEPLOY --> PORT["deploy-portainer-agent.yml\nPortainer Agent"]
```

Detail target ada di [ansible/README.md](ansible/README.md).

## Kenapa ada `variables.tf` dan `terraform.tfvars.example` sekaligus?

Singkat:
- `variables.tf` = schema/kontrak variabel (type + default aman)
- `terraform.tfvars.example` = template nilai yang mudah diedit user

Detail lengkap lihat:
- [terraform/docs/06-variables-vs-tfvars-example.md](terraform/docs/06-variables-vs-tfvars-example.md)

## Network posture per workspace

Setiap workspace punya posture inbound berbeda. Outbound tetap open untuk semua workspace.

```mermaid
flowchart LR
    DEV["dev\n3000, 9090, 9001"] --> D["eksperimen/debug"]
    QA["qa\n3000, 9090"] --> Q["validasi observability"]
    PROD["prod\nextra kosong []"] --> P["hanya default ports"]
```

Detail lengkap lihat:
- [terraform/docs/11-workspace-network-posture.md](terraform/docs/11-workspace-network-posture.md)
