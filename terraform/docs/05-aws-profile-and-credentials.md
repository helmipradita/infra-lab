# 05 - AWS Profile and Credentials

## Kenapa pakai AWS_PROFILE?

Terraform provider AWS baca credential dari AWS SDK chain.

Kalau banyak profile di `~/.aws/credentials`, `AWS_PROFILE` pilih profile yang dipakai command sekarang.

Contoh aman (pakai env file):
```bash
terraform workspace select dev
AWS_PROFILE=personal terraform plan -var-file=envs/dev.tfvars
```

## Setup profile baru

```bash
aws configure --profile aws-iac-lab
```

Lalu test:

```bash
AWS_PROFILE=aws-iac-lab aws sts get-caller-identity
```

## Pola run command

Dari folder `terraform/`:

```bash
AWS_PROFILE=personal terraform fmt
AWS_PROFILE=personal terraform validate
```

Dengan env + workspace:

```bash
terraform workspace new dev  || true
terraform workspace new qa   || true
terraform workspace new prod || true

terraform workspace select dev
AWS_PROFILE=personal terraform plan  -var-file=envs/dev.tfvars
AWS_PROFILE=personal terraform apply -var-file=envs/dev.tfvars

terraform workspace select qa
AWS_PROFILE=personal terraform plan  -var-file=envs/qa.tfvars

terraform workspace select prod
AWS_PROFILE=personal terraform plan  -var-file=envs/prod.tfvars
```

## Set default profile per shell session

```bash
export AWS_PROFILE=personal
```

Setelah ini, command tetap harus bawa `-var-file` sesuai env:

```bash
terraform workspace select dev
terraform plan  -var-file=envs/dev.tfvars
terraform apply -var-file=envs/dev.tfvars
```

Hindari `terraform plan/apply` polos tanpa `-var-file` di workflow multi-env.

## Diagram credential resolution

```mermaid
flowchart LR
    P["AWS_PROFILE=personal"] --> CFG["~/.aws/config"]
    P --> CREDS["~/.aws/credentials"]
    CFG --> TF["Terraform AWS Provider"]
    CREDS --> TF
```
