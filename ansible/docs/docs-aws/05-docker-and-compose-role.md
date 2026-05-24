# 05 - Docker and Compose Role

## Role Docker

File:

```text
roles/docker/tasks/main.yml
```

Tugas utama:
1. Install prerequisite package
2. Add Docker GPG key
3. Add Docker APT repository
4. Install Docker Engine
5. Add user `ubuntu` ke group `docker`
6. Ensure Docker service running dan enabled

## Flow Docker role

```mermaid
flowchart LR
    P["Install prerequisites"] --> G["Add Docker GPG key"]
    G --> R["Add Docker repo"]
    R --> I["Install Docker Engine"]
    I --> U["Add ubuntu to docker group"]
    U --> S["Start + enable docker"]
```

## Role Compose

File:

```text
roles/compose/tasks/main.yml
```

Tugas utama:
1. Install `docker-compose-plugin`
2. Verify dengan `docker compose version`
3. Tampilkan versi Compose di output Ansible

## Kenapa Docker dan Compose dipisah?

Supaya tiap concern jelas:
- `docker` = engine/runtime container
- `compose` = plugin untuk menjalankan `docker compose`

Ini juga memudahkan kalau nanti Compose perlu diganti source install-nya tanpa mengubah role Docker Engine.

## Setelah role selesai

User `ubuntu` sudah masuk group `docker`, tapi session SSH lama kadang belum langsung dapat group baru. Jika command `docker ps` tanpa sudo masih gagal, logout/login SSH ulang atau reconnect Ansible.
