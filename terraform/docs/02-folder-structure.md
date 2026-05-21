# 02 - Folder Structure

## Struktur saat ini

```text
terraform/
├── .terraform/                  # generated provider/plugin (jangan commit)
├── .terraform.lock.hcl          # lock provider version (commit)
├── envs/
│   ├── dev.tfvars               # config dev (instance_count=1)
│   ├── qa.tfvars                # config qa (instance_count=2)
│   └── prod.tfvars              # config prod (instance_count=3)
├── main.tf                      # resource AWS
├── outputs.tf                   # output terraform
├── terraform.tfvars             # nilai lokal (gitignored)
├── terraform.tfvars.example     # contoh nilai (commit)
├── terraform.tfstate            # state lokal (gitignored)
├── terraform.tfstate.backup     # backup state lokal (gitignored)
└── variables.tf                 # definisi variabel
```

## Kategori file

```mermaid
flowchart TB
    subgraph Source["Source of truth (ditulis manual)"]
      A[main.tf]
      B[variables.tf]
      C[outputs.tf]
      D[terraform.tfvars.example]
    end

    subgraph Local["Local runtime files"]
      E[terraform.tfvars]
      F[terraform.tfstate]
      G[terraform.tfstate.backup]
      H[.terraform/]
    end

    subgraph Lock["Version lock"]
      I[.terraform.lock.hcl]
    end
```

## Rule commit cepat

Commit:
- `main.tf`
- `variables.tf`
- `outputs.tf`
- `.terraform.lock.hcl`
- `terraform.tfvars.example`
- `envs/dev.tfvars`
- `envs/qa.tfvars`
- `envs/prod.tfvars`

Jangan commit:
- `terraform.tfvars`
- `terraform.tfstate*`
- `.terraform/`
