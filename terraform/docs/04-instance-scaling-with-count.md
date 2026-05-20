# 04 - Instance Scaling with count

## Current model

Sekarang instance pakai `count`:

```hcl
resource "aws_instance" "basic_ec2" {
  count = var.instance_count
  # ...
}
```

Artinya Terraform bikin:
- `aws_instance.basic_ec2[0]`
- `aws_instance.basic_ec2[1]`
- `aws_instance.basic_ec2[2]`
- dst sesuai nilai `instance_count`

## Scale up/down

### Scale 1 -> 3

`terraform.tfvars`
```hcl
instance_count = 3
```

```bash
terraform plan
terraform apply
```

### Scale 3 -> 1

`terraform.tfvars`
```hcl
instance_count = 1
```

```bash
terraform plan
terraform apply
```

Terraform akan destroy index tertinggi dulu (`[2]`, `[1]`), keep `[0]`.

## Destroy satu instance random

Pilih index target:

```bash
terraform state list | grep aws_instance.basic_ec2
```

Destroy satu index spesifik:

```bash
terraform destroy -target='aws_instance.basic_ec2[1]'
```

## Penting setelah destroy -target

`-target` itu operasi parsial. Best practice setelah itu:

```bash
terraform plan
```

Supaya lihat drift/perubahan sisa.

## Diagram lifecycle count

```mermaid
flowchart TB
    A["instance_count = 3"] --> B["apply"]
    B --> C["create [0],[1],[2]"]
    C --> D["destroy target [1]"]
    D --> E["remaining [0],[2]"]
    E --> F["set instance_count=2 + apply"]
    F --> G["terraform re-balance by index/state"]
```

## Shared SG vs per-instance SG

AWS docs: satu SG bisa attach ke banyak instance, dan rule update otomatis kena semua attached instance.

Best practice umum untuk role sama:
- **many instances, one shared SG**.

Pakai per-instance SG kalau policy tiap instance beda.
