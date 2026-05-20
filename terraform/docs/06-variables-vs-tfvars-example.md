# 06 - variables.tf vs terraform.tfvars.example

## Pertanyaan

Kenapa dua file ini sama-sama punya value?

- `variables.tf` juga ada default
- `terraform.tfvars.example` juga ada value contoh

## Jawaban singkat

Karena fungsi beda.

## Fungsi masing-masing

### `variables.tf` = schema + contract

Isi utama:
- nama variabel
- tipe variabel
- default aman (optional)

Contoh:
```hcl
variable "instance_count" {
  type    = number
  default = 3
}
```

Ini bikin module tetap bisa jalan walau belum ada `tfvars`.

### `terraform.tfvars.example` = template input user

Isi utama:
- contoh nilai yang biasa diedit user
- onboarding cepat (`cp ...example ...tfvars`)

Contoh:
```hcl
instance_count = 3
instance_type  = "t3.micro"
```

## Kenapa bukan satu file saja?

Kalau cuma `variables.tf`:
- user baru bingung nilai yang biasa diedit di mana.

Kalau cuma `tfvars` tanpa schema kuat:
- type/contract tidak jelas.
- validasi lebih lemah.

Gabungan dua file = jelas + reusable.

## Precedence ringkas

```mermaid
flowchart TB
    A["CLI -var / -var-file"] --> E["Final value"]
    B["terraform.tfvars / *.auto.tfvars"] --> E
    C["Env TF_VAR_*"] --> E
    D["variables.tf default"] --> E
```

(Default dipakai kalau tidak dioverride sumber lain.)

## Praktik yang direkomendasikan

- Simpan **default aman** di `variables.tf`.
- Simpan **contoh edit** di `terraform.tfvars.example` (commit).
- Simpan **nilai lokal nyata** di `terraform.tfvars` (jangan commit).
