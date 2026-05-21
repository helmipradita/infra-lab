# 01 - File Order and Reading Flow

## Urutan baca yang benar (multi-env)

1. `variables.tf` -> lihat nama, tipe, default variabel
2. `envs/<env>.tfvars` -> lihat nilai env aktif (`dev|qa|prod`)
3. `main.tf` -> lihat resource dan referensi `var.*`
4. `outputs.tf` -> lihat apa yang keluar setelah apply

## Dependency flow

```mermaid
flowchart LR
    V["variables.tf\n(schema)"] --> M["main.tf\n(resource logic)"]
    E["envs/<env>.tfvars\n(env values)"] --> M
    W["terraform workspace select <env>\n(state env)"] --> M
    M --> O["outputs.tf\n(result)"]
    C["~/.aws/credentials + ~/.aws/config\n(AWS_PROFILE)"] --> M
```

## Contoh kecil

`variables.tf`
```hcl
variable "instance_count" {
  type    = number
  default = 3
}
```

`envs/dev.tfvars`
```hcl
instance_count = 1
```

`main.tf`
```hcl
resource "aws_instance" "basic_ec2" {
  count = var.instance_count
  # ...
}
```

## Catatan

- Di workflow multi-env repo ini, nilai utama datang dari `envs/<env>.tfvars`.
- `workspace` hanya pisah state, bukan auto-load var-file.
- Selalu pair: `workspace <env>` + `-var-file=envs/<env>.tfvars`.
