# Dokumentasi Ansible

Dokumentasi Ansible dipisah per cloud provider.

## Struktur

```mermaid
flowchart TB
    ANSIBLE["ansible/docs/\nDokumentasi Ansible"]
    ANSIBLE --> AWS["docs-aws/\nProvider AWS"]
    ANSIBLE --> DO["digitalocean/\nProvider DigitalOcean\ncoming soon"]

    AWS --> DOCS["00-11 numbered docs\nkonsep dan referensi"]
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
2. Baca numbered docs `00` sampai `11` untuk konsep dan referensi
3. Masuk ke workspace folder (`dev/`, `qa/`, `prod/`) untuk detail infra per environment
4. Untuk shortcut deploy dev, baca [../README.md](../README.md#makefile-target-dev)

## Shortcut Makefile dev

Target Makefile dev berjalan dari root repo dan membungkus command Ansible yang ada.

```bash
make ansible-dev-ping
make ansible-dev-deploy
```

```mermaid
flowchart LR
    Root["root repo\nMakefile"] --> Ping["ansible-dev-ping"]
    Root --> Deploy["ansible-dev-deploy"]
    Deploy --> Site["site.yml"]
    Deploy --> Monitoring["deploy-monitoring.yml"]
    Deploy --> Portainer["deploy-portainer-agent.yml"]
```
