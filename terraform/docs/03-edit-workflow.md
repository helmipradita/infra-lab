# 03 - Edit Workflow

## Workflow umum edit Terraform

```mermaid
flowchart LR
    E["Edit file"] --> FMT["make terraform-fmt"]
    FMT --> VAL["make terraform-validate"]
    VAL --> PLAN["make terraform-<env>-plan"]
    PLAN --> APPLY["make terraform-<env>-apply"]
```

## Kalau ubah apa, edit file mana?

### 1) Ubah spek instance (type/AMI/disk/count)
Edit: `envs/<env>.tfvars`

Contoh:
```hcl
instance_type = "t3.small"
instance_count = 3
```

### 2) Tambah variabel baru
Urutan edit:
1. `variables.tf` (definisi)
2. `envs/<env>.tfvars` (nilai env aktif)
3. `main.tf` (pakai `var.<name>`)

Contoh:

`variables.tf`
```hcl
variable "enable_detailed_monitoring" {
  type    = bool
  default = false
}
```

`envs/dev.tfvars`
```hcl
enable_detailed_monitoring = true
```

`main.tf`
```hcl
monitoring = var.enable_detailed_monitoring
```

### 3) Tambah output
Edit: `outputs.tf`

Contoh:
```hcl
output "instance_arns" {
  value = aws_instance.basic_ec2[*].arn
}
```

## Checklist sebelum apply

Jalur utama dari root repo:

- `make terraform-fmt`
- `make terraform-validate`
- `make terraform-<env>-plan` (review)
- baru `make terraform-<env>-apply`

Target Makefile otomatis menjalankan `terraform workspace select <env> || terraform workspace new <env>` dan memakai `envs/<env>.tfvars`. Detail lengkap lihat [13-terraform-makefile-targets.md](13-terraform-makefile-targets.md).
