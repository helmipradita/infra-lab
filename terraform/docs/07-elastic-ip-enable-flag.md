# 07 - Elastic IP (enable_eip true/false)

## Tujuan

Dokumen ini jelaskan flow baru Elastic IP (EIP) per environment.

Masalah umum:
- Public IP EC2 bisa berubah saat recreate instance.
- Kalau DNS/whitelist pakai IP lama, akses bisa putus.

Solusi di repo ini:
- Pakai variabel `enable_eip` (bool)
- `true` -> buat EIP + attach ke tiap instance
- `false` -> tidak buat EIP

---

## Variabel terkait

Di `variables.tf`:

```hcl
variable "enable_eip" {
  type    = bool
  default = false
}
```

Di env file:
- `envs/dev.tfvars` -> `enable_eip = false`
- `envs/qa.tfvars` -> `enable_eip = false`
- `envs/prod.tfvars` -> `enable_eip = true`

---

## Flow resource saat `enable_eip = true`

Resource tambahan:
- `aws_eip.basic_ec2[count]`
- `aws_eip_association.basic_ec2[count]`

Count EIP ikut `instance_count`.

```mermaid
flowchart TB
    A[enable_eip = true] --> B[create aws_instance.basic_ec2 count=N]
    A --> C[create aws_eip.basic_ec2 count=N]
    B --> D[aws_eip_association.basic_ec2 count=N]
    C --> D
    D --> E[instance i pakai Elastic IP i]
```

---

## Flow resource saat `enable_eip = false`

Tidak ada EIP dan tidak ada association.

```mermaid
flowchart TB
    A[enable_eip = false] --> B[create aws_instance.basic_ec2 count=N]
    A --> C[skip aws_eip.basic_ec2]
    A --> D[skip aws_eip_association.basic_ec2]
```

---

## Mapping env di repo ini

```mermaid
flowchart LR
    DEV[dev\ninstance_count=1\nenable_eip=false] --> R1[EC2 only]
    QA[qa\ninstance_count=2\nenable_eip=false] --> R2[EC2 only]
    PROD[prod\ninstance_count=3\nenable_eip=true] --> R3[EC2 + EIP per instance]
```

---

## Cara run yang benar (wajib pakai var-file)

`workspace` tidak otomatis load `envs/<env>.tfvars`.

```bash
terraform workspace select dev
terraform plan  -var-file=envs/dev.tfvars
terraform apply -var-file=envs/dev.tfvars

terraform workspace select qa
terraform plan  -var-file=envs/qa.tfvars
terraform apply -var-file=envs/qa.tfvars

terraform workspace select prod
terraform plan  -var-file=envs/prod.tfvars
terraform apply -var-file=envs/prod.tfvars
```

Kalau lupa `-var-file`, env bisa ketuker nilai (contoh: `qa` kebaca nilai `dev`).

---

## Output terkait EIP

Saat `enable_eip=true`, output ini akan terisi:
- `eip_allocation_ids`
- `eip_public_ips`

Saat `enable_eip=false`, output EIP kosong (`[]`).

---

## Catatan operasional

- EIP cocok buat endpoint yang butuh IP statis.
- EIP sebaiknya dipakai seperlunya (biaya/public IPv4 governance).
- Di desain ini: prod stabil pakai EIP, dev/qa tetap sederhana tanpa EIP.
