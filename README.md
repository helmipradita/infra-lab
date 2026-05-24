# AWS IaC Lab

Sandbox Infrastructure as Code untuk AWS.

Repo ini dipisah biar scalable:
- Root README = overview + index
- Detail Terraform = `terraform/docs/`
- Detail Ansible = nanti di folder docs Ansible terpisah

## Repo Structure (high level)

```text
aws-iac-lab/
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
└── (future) ansible/
```

## Terraform Docs

Masuk ke:
- [terraform/docs/README.md](terraform/docs/README.md)

Chapter lengkap ada di sana (flow file, workflow edit, scaling count, profile AWS, dsb).

## Quick Start Terraform

```bash
cd terraform
terraform init
terraform workspace new dev || true
terraform workspace new qa || true
terraform workspace new prod || true

terraform workspace select dev
AWS_PROFILE=personal terraform plan -var-file=envs/dev.tfvars
AWS_PROFILE=personal terraform apply -var-file=envs/dev.tfvars
```

Contoh env lain:

```bash
terraform workspace select qa
AWS_PROFILE=personal terraform plan -var-file=envs/qa.tfvars

terraform workspace select prod
AWS_PROFILE=personal terraform plan -var-file=envs/prod.tfvars
```

## Ansible Docs

Masuk ke:
- [ansible/README.md](ansible/README.md)
- [ansible/docs/README.md](ansible/docs/README.md)

Provider:
- [AWS](ansible/docs/docs-aws/README.md)
- [DigitalOcean (coming soon)](ansible/docs/digitalocean/README.md)

Referensi penting:
- [Port forwarding vs reverse proxy](ansible/docs/docs-aws/10-port-forwarding-vs-reverse-proxy.md)
- [Playbooks, roles, dan Jinja templates](ansible/docs/docs-aws/11-playbooks-roles-and-jinja-templates.md)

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
    DEV["dev\nsemua lab ports"] --> D["eksperimen/debug"]
    QA["qa\n3000, 9090, 9443"] --> Q["validasi observability"]
    PROD["prod\nextra kosong []"] --> P["hanya default ports"]
```

Detail lengkap lihat:
- [terraform/docs/11-workspace-network-posture.md](terraform/docs/11-workspace-network-posture.md)
