# 02 - Struktur Folder

## Struktur saat ini

```text
ansible/
├── ansible.cfg                  # konfigurasi Ansible untuk project ini
├── site.yml                     # playbook utama
├── inventory/
│   ├── hosts.example            # template inventory yang dicommit
│   ├── hosts                    # inventory lokal berisi IP asli, gitignored
│   └── group_vars/
│       ├── all.yml              # variabel default semua host
│       ├── dev.yml              # override variabel untuk group dev
│       ├── qa.yml               # override variabel untuk group qa
│       └── prod.yml             # override variabel untuk group prod
├── roles/
│   ├── docker/
│   │   └── tasks/main.yml       # install Docker Engine
│   ├── compose/
│   │   └── tasks/main.yml       # install Docker Compose plugin
│   └── nvm_lts/
│       └── tasks/main.yml       # install NVM + Node.js LTS
└── docs/                        # dokumentasi Ansible
```

## Kategori file

```mermaid
flowchart TB
    subgraph Config["Konfigurasi utama"]
      A[ansible.cfg]
      B[site.yml]
    end

    subgraph Inventory["Inventory dan env"]
      C[inventory/hosts.example]
      K[inventory/hosts]
      D[group_vars/all.yml]
      E[group_vars/dev.yml]
      F[group_vars/qa.yml]
      G[group_vars/prod.yml]
    end

    subgraph Roles["Logika automation"]
      H[roles/docker/tasks/main.yml]
      I[roles/compose/tasks/main.yml]
      J[roles/nvm_lts/tasks/main.yml]
    end
```

## Aturan commit cepat

Commit:
- `ansible.cfg`
- `site.yml`
- `inventory/hosts.example`
- `inventory/group_vars/*.yml`
- `roles/**/tasks/main.yml`
- `docs/*.md`

Jangan commit:
- `inventory/hosts` karena berisi IP asli lokal
- private key `.pem`
- password/token/secret
- generated temporary files seperti `.retry`
