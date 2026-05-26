# Dokumentasi Ansible

Dokumentasi Ansible dipisah per cloud provider.

## Struktur

```mermaid
flowchart TB
    ANSIBLE["ansible/docs/\nDokumentasi Ansible"]
    ANSIBLE --> AWS["docs-aws/\nProvider AWS"]
    ANSIBLE --> DO["digitalocean/\nProvider DigitalOcean\ncoming soon"]

    AWS --> DOCS["00-10 numbered docs\nkonsep dan referensi"]
    AWS --> DEV["dev/\ninfra workspace dev"]
    AWS --> QA["qa/\ninfra workspace qa"]
    AWS --> PROD["prod/\ninfra workspace prod"]

    DO --> COMING["coming soon"]
```

## Provider

| Provider | Status | Link |
|---|---|---|
| AWS | Aktif | [docs-aws/README.md](docs-aws/README.md) |
| DigitalOcean | Coming soon | [digitalocean/README.md](digitalocean/README.md) |

## Cara baca

1. Mulai dari provider yang dipakai, misalnya [docs-aws/README.md](docs-aws/README.md)
2. Baca numbered docs `00` sampai `10` untuk konsep dan referensi
3. Masuk ke workspace folder (`dev/`, `qa/`, `prod/`) untuk detail infra per environment
