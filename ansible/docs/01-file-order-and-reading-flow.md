# 01 - Urutan File dan Alur Baca

## Urutan baca yang benar

1. `ansible.cfg` -> lihat config dasar Ansible
2. `inventory/hosts.example` -> lihat template target server, env group, SSH user, dan private key
3. `inventory/hosts` -> inventory lokal hasil copy template, berisi IP asli dan di-ignore git
4. `inventory/group_vars/all.yml` -> lihat default variable untuk semua host
5. `inventory/group_vars/<env>.yml` -> lihat override variable untuk env aktif (`dev|qa|prod`)
6. `site.yml` -> lihat playbook utama dan urutan role yang dijalankan
7. `roles/docker/tasks/main.yml` -> lihat step install Docker Engine
8. `roles/compose/tasks/main.yml` -> lihat step install Docker Compose plugin
9. `roles/nvm_lts/tasks/main.yml` -> lihat step install NVM + Node.js LTS

## Alur dependensi

```mermaid
flowchart LR
    C["ansible.cfg\n(konfigurasi)"] --> HE["inventory/hosts.example\n(template inventory)"]
    HE --> I["inventory/hosts\n(inventory lokal)"]
    I --> GV["group_vars/all.yml\n(variabel default)"]
    I --> EV["group_vars/<env>.yml\n(override env)"]
    GV --> P["site.yml\n(playbook)"]
    EV --> P
    P --> D["roles/docker"]
    P --> CMP["roles/compose"]
    P --> N["roles/nvm_lts\njika install_nvm_lts=true"]
```

## Contoh kecil

`inventory/hosts.example` lalu copy ke `inventory/hosts`
```ini
[dev]
54.123.45.67

[ec2:children]
dev

[ec2:vars]
ansible_user=ubuntu
ansible_ssh_private_key_file=~/.ssh/your-aws-key-pair.pem
```

`inventory/group_vars/dev.yml`
```yaml
---
install_nvm_lts: true
```

`site.yml`
```yaml
---
- name: Bootstrap EC2 untuk workload Docker
  hosts: ec2
  become: true

  roles:
    - role: docker
    - role: compose
    - role: nvm_lts
      when: install_nvm_lts | bool
```

## Catatan

- `hosts: ec2` berarti playbook menargetkan semua host di group `[ec2]`.
- `[ec2:children]` membuat `dev`, `qa`, dan `prod` ikut masuk group `ec2`.
- Gunakan `--limit dev` / `--limit qa` / `--limit prod` untuk menjalankan env tertentu saja.
