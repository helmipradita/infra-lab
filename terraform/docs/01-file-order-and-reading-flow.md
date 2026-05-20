# 01 - File Order and Reading Flow

## Urutan baca yang benar

1. `variables.tf` -> lihat nama, tipe, default variabel
2. `terraform.tfvars` -> lihat nilai yang dipakai environment lokal
3. `main.tf` -> lihat resource dan referensi `var.*`
4. `outputs.tf` -> lihat apa yang keluar setelah apply

## Dependency flow

```mermaid
flowchart LR
    V["variables.tf\n(schema)"] --> M["main.tf\n(resource logic)"]
    T["terraform.tfvars\n(local values)"] --> M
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

`terraform.tfvars`
```hcl
instance_count = 3
```

`main.tf`
```hcl
resource "aws_instance" "basic_ec2" {
  count = var.instance_count
  # ...
}
```

## Catatan

`terraform.tfvars` override nilai default di `variables.tf` untuk local run.
