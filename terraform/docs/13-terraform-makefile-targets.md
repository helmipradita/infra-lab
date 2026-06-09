# 13 - Terraform Makefile Targets

Root `Makefile` menyediakan shortcut Terraform untuk `dev`, `qa`, dan `prod` agar workspace dan `tfvars` selalu dipakai berpasangan.

Tujuan utamanya mengurangi risiko menjalankan command manual seperti:

```bash
terraform workspace select dev
terraform plan -var-file=envs/qa.tfvars
```

## Mental model

```text
Make target = command aman dari root repo
workspace   = state environment
var-file    = nilai konfigurasi environment
AWS_PROFILE = credential AWS yang dipakai Terraform
```

```mermaid
flowchart LR
    User["User di root repo"] --> Make["make terraform-<env>-<action>"]
    Make --> WS["terraform workspace select <env>\natau workspace new <env>"]
    WS --> Cmd["terraform <action>\n-var-file=envs/<env>.tfvars"]
    Cmd --> AWS["AWS provider\nAWS_PROFILE"]
    Cmd --> State["Terraform state\nworkspace <env>"]
```

## Variable Makefile

Root `Makefile` memakai variable berikut:

```makefile
TERRAFORM_DIR := terraform
AWS_PROFILE ?= personal
```

Artinya default command memakai AWS profile `personal`.

Override profile bisa dilakukan saat menjalankan make:

```bash
make terraform-dev-plan AWS_PROFILE=other-profile
```

## Target global

| Target | Fungsi | Cloud impact |
|---|---|---|
| `make terraform-fmt` | Format semua file Terraform dengan `terraform fmt -recursive` | Tidak |
| `make terraform-validate` | Validasi konfigurasi Terraform | Tidak |

```mermaid
flowchart LR
    Edit["Edit .tf / .tfvars"] --> Fmt["make terraform-fmt"]
    Fmt --> Validate["make terraform-validate"]
    Validate --> Plan["make terraform-<env>-plan"]
```

## Target dev

| Target | Command inti | Fungsi |
|---|---|---|
| `make terraform-dev-init` | `terraform init` | Init provider/backend di folder Terraform |
| `make terraform-dev-workspace` | `terraform workspace select dev \|\| terraform workspace new dev` | Pilih atau buat workspace `dev` |
| `make terraform-dev-plan` | `terraform plan -var-file=envs/dev.tfvars` | Preview perubahan dev |
| `make terraform-dev-apply` | `terraform apply -var-file=envs/dev.tfvars` | Apply perubahan dev |
| `make terraform-dev-destroy` | `terraform destroy -var-file=envs/dev.tfvars` | Destroy resource dev |

Flow dev:

```mermaid
sequenceDiagram
    participant User
    participant Make
    participant TF as Terraform
    participant AWS

    User->>Make: make terraform-dev-plan
    Make->>TF: workspace select dev || workspace new dev
    Make->>TF: plan -var-file=envs/dev.tfvars
    TF->>AWS: read current AWS state
    AWS-->>TF: resource state
    TF-->>User: plan output dev
```

## Target qa

| Target | Command inti | Fungsi |
|---|---|---|
| `make terraform-qa-init` | `terraform init` | Init provider/backend di folder Terraform |
| `make terraform-qa-workspace` | `terraform workspace select qa \|\| terraform workspace new qa` | Pilih atau buat workspace `qa` |
| `make terraform-qa-plan` | `terraform plan -var-file=envs/qa.tfvars` | Preview perubahan qa |
| `make terraform-qa-apply` | `terraform apply -var-file=envs/qa.tfvars` | Apply perubahan qa |
| `make terraform-qa-destroy` | `terraform destroy -var-file=envs/qa.tfvars` | Destroy resource qa |

Flow qa:

```mermaid
flowchart LR
    Target["make terraform-qa-plan"] --> Workspace["workspace: qa"]
    Workspace --> Vars["envs/qa.tfvars"]
    Vars --> Plan["terraform plan"]
    Plan --> Review["review perubahan qa"]
```

## Target prod

| Target | Command inti | Fungsi |
|---|---|---|
| `make terraform-prod-init` | `terraform init` | Init provider/backend di folder Terraform |
| `make terraform-prod-workspace` | `terraform workspace select prod \|\| terraform workspace new prod` | Pilih atau buat workspace `prod` |
| `make terraform-prod-plan` | `terraform plan -var-file=envs/prod.tfvars` | Preview perubahan prod |
| `make terraform-prod-apply` | `terraform apply -var-file=envs/prod.tfvars` | Apply perubahan prod |
| `make terraform-prod-destroy` | `terraform destroy -var-file=envs/prod.tfvars` | Destroy resource prod |

Flow prod:

```mermaid
flowchart LR
    Target["make terraform-prod-plan"] --> Workspace["workspace: prod"]
    Workspace --> Vars["envs/prod.tfvars"]
    Vars --> Plan["terraform plan"]
    Plan --> Review["review perubahan prod"]
    Review --> Apply["make terraform-prod-apply\nmanual confirmation"]
```

## Urutan kerja yang disarankan

Untuk edit biasa:

```bash
make terraform-fmt
make terraform-validate
make terraform-dev-plan
make terraform-dev-apply
```

Untuk qa/prod, biasakan review plan dulu:

```bash
make terraform-qa-plan
make terraform-prod-plan
```

Kalau sudah yakin:

```bash
make terraform-qa-apply
make terraform-prod-apply
```

## Destroy

Destroy tetap tersedia, tapi harus dipakai hati-hati:

```bash
make terraform-dev-destroy
make terraform-qa-destroy
make terraform-prod-destroy
```

`terraform destroy` tetap meminta konfirmasi manual dari Terraform sebelum resource dihapus.

```mermaid
flowchart TB
    Destroy["make terraform-<env>-destroy"] --> Workspace["select workspace <env>"]
    Workspace --> VarFile["use envs/<env>.tfvars"]
    VarFile --> Prompt["Terraform confirmation prompt"]
    Prompt -->|yes| Delete["delete AWS resources"]
    Prompt -->|no| Cancel["cancel"]
```

## Perbandingan manual vs Makefile

| Cara | Risiko | Rekomendasi |
|---|---|---|
| Manual `terraform workspace select` + `terraform plan -var-file=...` | Bisa salah pairing workspace dan tfvars | Pakai saat debug khusus |
| `make terraform-<env>-plan` | Workspace dan tfvars sudah terikat | Default harian |
| `make terraform-<env>-apply` | Tetap cloud-impacting, tapi env lebih jelas | Pakai setelah review plan |
| `make terraform-<env>-destroy` | Menghapus resource AWS env terkait | Pakai hanya jika memang ingin cleanup env |

## Quick reference

```bash
make terraform-fmt
make terraform-validate

make terraform-dev-init
make terraform-dev-plan
make terraform-dev-apply
make terraform-dev-destroy

make terraform-qa-init
make terraform-qa-plan
make terraform-qa-apply
make terraform-qa-destroy

make terraform-prod-init
make terraform-prod-plan
make terraform-prod-apply
make terraform-prod-destroy
```

Override AWS profile:

```bash
make terraform-dev-plan AWS_PROFILE=personal
make terraform-qa-plan AWS_PROFILE=other-profile
```
