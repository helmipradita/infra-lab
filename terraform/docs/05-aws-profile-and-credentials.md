# 05 - AWS Profile and Credentials

## Kenapa pakai AWS_PROFILE?

Terraform provider AWS baca credential dari AWS SDK chain.

Kalau banyak profile di `~/.aws/credentials`, `AWS_PROFILE` pilih profile yang dipakai command sekarang.

Contoh aman dari root repo:
```bash
make terraform-dev-plan
```

Override profile jika perlu:
```bash
make terraform-dev-plan AWS_PROFILE=infra-lab
```

## Setup profile baru

```bash
aws configure --profile infra-lab
```

Lalu test:

```bash
AWS_PROFILE=infra-lab aws sts get-caller-identity
```

## Pola run command

Dari root repo, gunakan Makefile:

```bash
make terraform-fmt
make terraform-validate

make terraform-dev-plan
make terraform-dev-apply

make terraform-qa-plan
make terraform-prod-plan
```

Makefile memakai default `AWS_PROFILE=personal` dan otomatis memasangkan workspace dengan `envs/<env>.tfvars`.

## Set default profile per shell session

```bash
export AWS_PROFILE=personal
```

Setelah ini, Makefile tetap bisa dipakai tanpa override profile:

```bash
make terraform-dev-plan
make terraform-dev-apply
```

Hindari `terraform plan/apply` polos tanpa `-var-file` di workflow multi-env. Detail Makefile lihat [13-terraform-makefile-targets.md](13-terraform-makefile-targets.md).

## Diagram credential resolution

```mermaid
flowchart LR
    P["AWS_PROFILE=personal"] --> CFG["~/.aws/config"]
    P --> CREDS["~/.aws/credentials"]
    CFG --> TF["Terraform AWS Provider"]
    CREDS --> TF
```
