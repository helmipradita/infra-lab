# 06 - NVM LTS Role

## Fungsi role

File:

```text
roles/nvm_lts/tasks/main.yml
```

Role ini install:
- NVM latest sesuai script yang dipakai di role
- Node.js LTS
- Default Node alias ke `lts/*`
- NVM load snippet ke `/home/ubuntu/.bashrc`

## Role ini berjalan sebagai user `ubuntu`

Walaupun playbook memakai `become: true`, task NVM memakai:

```yaml
become: false
```

Tujuannya supaya NVM terinstall ke home user SSH, yaitu:

```text
/home/ubuntu/.nvm
```

Bukan ke root.

## Enable / disable role

Di `site.yml`:

```yaml
- role: nvm_lts
  when: install_nvm_lts | bool
```

Variable default:

`inventory/group_vars/all.yml`
```yaml
---
install_nvm_lts: false
```

Override dev:

`inventory/group_vars/dev.yml`
```yaml
---
install_nvm_lts: true
```

## Contoh policy env

```text
dev  -> install NVM LTS
qa   -> tidak install NVM LTS default
prod -> tidak install NVM LTS default
```

Kalau QA butuh Node juga:

`inventory/group_vars/qa.yml`
```yaml
---
install_nvm_lts: true
```

## Verifikasi manual di server

SSH ke host lalu:

```bash
source ~/.nvm/nvm.sh
nvm --version
node --version
npm --version
```
