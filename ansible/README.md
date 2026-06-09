# Ansible

Folder ini berisi automation untuk bootstrap EC2 setelah infrastruktur dibuat oleh Terraform.

## Fungsi utama

Ansible dipakai untuk masuk ke EC2 via SSH lalu menyiapkan runtime aplikasi.

Current setup:
- Baseline OS: package utilitas, timezone, dan time sync
- Security update otomatis via unattended-upgrades
- SSH hardening: password login off, root login off, public key auth on
- Swap fallback per environment untuk membantu instance kecil
- Install Docker Engine dan add user `ubuntu` ke group `docker`
- Install Docker Compose plugin
- Optional install NVM + Node.js LTS per environment
- Deploy Portainer Agent di port `9001` untuk dikelola dari Portainer Server central di device local
- Deploy monitoring stack direct: Grafana `3000`, Prometheus `9090`, Node Exporter, cAdvisor, Loki, Alloy
- Provision datasource Prometheus dan Loki otomatis di Grafana
- Provision dashboard cAdvisor Docker Insights otomatis di Grafana
- Provision Prometheus native alert rules untuk belajar state `inactive`, `pending`, dan `firing` tanpa Alertmanager
- Configure Prometheus/Loki retention dan Docker log rotation dari `group_vars`

## Flow Terraform ke Ansible

```mermaid
flowchart LR
    T["Terraform\ncreate EC2"] --> O["terraform output public_ips"]
    O --> H["ansible/inventory/hosts\ntempel IP lokal"]
    H --> P["ansible/site.yml\nbootstrap"]
    P --> Base["os_baseline + unattended_upgrades\nssh_hardening + swap"]
    Base --> D["roles/docker\ninstall Docker"]
    D --> C["roles/compose\ninstall Compose"]
    C --> N["roles/nvm_lts\noptional Node LTS"]
    N --> S["deploy app stacks"]
    S --> Agent["Portainer Agent :9001"]
    S --> Monitoring["Grafana :3000\nPrometheus :9090\nExporters + Logs + Alert rules"]
    Local["Local device\nPortainer Server"] --> Agent
```

## Struktur singkat

```text
ansible/
├── ansible.cfg
├── site.yml
├── inventory/
│   ├── hosts.example
│   ├── hosts
│   └── group_vars/
├── roles/
│   ├── os_baseline/
│   ├── unattended_upgrades/
│   ├── ssh_hardening/
│   ├── swap/
│   ├── docker/
│   ├── compose/
│   ├── nvm_lts/
│   ├── portainer_agent/
│   └── monitoring_stack/
├── playbooks/
│   ├── deploy-portainer-agent.yml
│   └── deploy-monitoring.yml
└── docs/
    ├── README.md
    ├── docs-aws/
    └── digitalocean/
```

## Multi-env model

Ansible tidak punya workspace seperti Terraform. Di folder ini env dipisah dengan inventory group:

```ini
[dev]
# tempel IP dev

[qa]
# tempel IP qa

[prod]
# tempel IP prod

[ec2:children]
dev
qa
prod
```

## Cara pakai cepat

Ambil IP dari Terraform:

```bash
cd ../terraform
terraform workspace select dev
terraform output public_ips
```

Buat inventory lokal jika belum ada:

```bash
cp inventory/hosts.example inventory/hosts
```

Tempel IP ke:

```text
ansible/inventory/hosts
```

Bootstrap dan deploy stack dari root repo:

```bash
make ansible-dev-ping
make ansible-dev-syntax
make ansible-dev-deploy
```

Target `ansible-dev-deploy` menjalankan `site.yml`, lalu monitoring stack, lalu Portainer Agent.

```mermaid
flowchart LR
    Ping["make ansible-dev-ping\ncek SSH inventory dev"] --> Syntax["make ansible-dev-syntax\ncek YAML playbook"]
    Syntax --> Deploy["make ansible-dev-deploy"]
    Deploy --> Bootstrap["make ansible-dev-bootstrap\nsite.yml"]
    Deploy --> Monitoring["make ansible-dev-monitoring\nGrafana + Prometheus"]
    Deploy --> Portainer["make ansible-dev-portainer\nPortainer Agent"]
```

## Makefile target dev

| Target | Command yang dijalankan | Fungsi |
|---|---|---|
| `make ansible-dev-ping` | `ansible dev -m ping` | Cek koneksi SSH ke inventory group `dev` |
| `make ansible-dev-syntax` | `ansible-playbook ... --syntax-check` | Cek syntax semua playbook utama |
| `make ansible-dev-bootstrap` | `ansible-playbook site.yml --limit dev` | Install Docker, Compose, dan NVM LTS untuk dev |
| `make ansible-dev-monitoring` | `ansible-playbook playbooks/deploy-monitoring.yml --limit dev` | Deploy Grafana, Prometheus, Node Exporter, cAdvisor, Loki, Alloy |
| `make ansible-dev-portainer` | `ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev` | Deploy Portainer Agent |
| `make ansible-dev-deploy` | bootstrap -> monitoring -> portainer | Full deploy Ansible dev |

## Use case umum

```bash
make ansible-dev-ping
make ansible-dev-syntax
make ansible-dev-bootstrap
make ansible-dev-monitoring
make ansible-dev-portainer
make ansible-dev-deploy
```

Raw Ansible command tetap bisa dipakai jika perlu debug langsung:

```bash
cd ansible
ansible-playbook site.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev
```

## Variable dinamis dari group_vars

Sebagian besar setting runtime dikontrol dari `inventory/group_vars/all.yml`, lalu bisa dioverride per env di `inventory/group_vars/dev.yml`, `qa.yml`, atau `prod.yml`.

| Area | Variable utama | Default |
|---|---|---|
| OS baseline | `os_baseline_timezone`, `os_baseline_packages` | `Asia/Jakarta`, utilitas dasar |
| Security updates | `unattended_upgrades_enabled`, `unattended_upgrades_auto_reboot` | enabled, auto reboot off |
| SSH hardening | `ssh_password_authentication`, `ssh_permit_root_login` | password/root login off |
| Swap fallback | `swap_enabled`, `swap_size_mb`, `swap_swappiness` | enabled, 512 MiB, swappiness 10 |
| Docker | `docker_apt_arch` | `amd64` |
| NVM | `install_nvm_lts`, `nvm_version`, `node_lts_alias` | disabled global, `v0.40.3`, `lts/*` |
| Monitoring | `prometheus_scrape_interval`, `prometheus_evaluation_interval` | `15s`, `15s` |
| Storage | `prometheus_retention_*`, `loki_retention_period` | `7d`/`2GB`, `168h` |
| Logs | `docker_log_max_size`, `docker_log_max_file` | `10m`, `3` |
| Compose limits | `docker_compose_resource_limits` | per service |

```mermaid
flowchart TB
    All["group_vars/all.yml\ndefault global"] --> Dev["group_vars/dev.yml\noverride dev"]
    All --> QA["group_vars/qa.yml\noverride qa"]
    All --> Prod["group_vars/prod.yml\noverride prod"]
    Dev --> Roles["roles membaca variable"]
    QA --> Roles
    Prod --> Roles
```

## Prometheus native alert rules

Monitoring stack merender rule file Prometheus ke `/opt/monitoring/alert_rules/infra-lab.rules.yml` dan Prometheus memuatnya lewat `rule_files`.

Rule ini belum mengirim notifikasi karena belum memakai Alertmanager. Tujuannya untuk belajar state alert di Prometheus:

```text
inactive -> pending -> firing -> resolved
```

Cek setelah deploy:

```bash
curl http://<public-ip>:9090/api/v1/rules
curl http://<public-ip>:9090/api/v1/alerts
```

```mermaid
flowchart LR
    Rules["alert_rules/infra-lab.rules.yml.j2"] --> Rendered["/opt/monitoring/alert_rules/infra-lab.rules.yml"]
    Rendered --> Prom["Prometheus rule_files"]
    Prom --> States["inactive / pending / firing"]
```

## Resource, retention, dan log rotation container

Docker Compose resource limit dikontrol dari `inventory/group_vars/all.yml` lewat `docker_compose_resource_limits`. Default saat ini disesuaikan untuk lab 2 vCPU / sekitar 4 GiB RAM.

Prometheus memakai scrape/evaluation interval default `15s`, TSDB retention `7d` atau `2GB`, Loki menyimpan logs selama `168h`, dan setiap service Compose memakai Docker `json-file` log rotation `10m` x `3` file.

Jika instance size berubah, override full map di `inventory/group_vars/<env>.yml`. Jika perlu mematikan limit untuk env tertentu, set `docker_compose_resource_limits_enabled: false`.

Cek hasil runtime setelah deploy:

```bash
docker stats --no-stream
docker inspect grafana --format '{{.HostConfig.Memory}} {{.HostConfig.NanoCpus}}'
docker inspect grafana --format '{{json .HostConfig.LogConfig}}'
```

## File penting

- `ansible.cfg` -- config default Ansible
- `site.yml` -- bootstrap Docker, Compose, optional NVM
- `inventory/hosts.example` -- template inventory yang aman dicommit
- `inventory/hosts` -- inventory lokal berisi IP asli, di-ignore git
- `inventory/group_vars/*.yml` -- variable default/per-env, termasuk Docker Compose resource limits
- `roles/docker/tasks/main.yml` -- install Docker Engine
- `roles/compose/tasks/main.yml` -- install Docker Compose plugin
- `roles/nvm_lts/tasks/main.yml` -- install NVM + Node.js LTS
- `roles/portainer_agent/tasks/main.yml` -- deploy Portainer Agent
- `roles/portainer_agent/templates/docker-compose.yml.j2` -- template compose Portainer Agent
- `roles/monitoring_stack/tasks/main.yml` -- deploy monitoring stack
- `roles/monitoring_stack/templates/docker-compose.yml.j2` -- template compose monitoring
- `roles/monitoring_stack/templates/prometheus.yml.j2` -- template config Prometheus, scrape interval, dan rule files
- `roles/monitoring_stack/templates/alert_rules/infra-lab.rules.yml.j2` -- template Prometheus native alert rules
- `roles/monitoring_stack/templates/loki.yml.j2` -- template config Loki
- `roles/monitoring_stack/templates/alloy.config.alloy.j2` -- template config Grafana Alloy untuk Docker logs
- `playbooks/deploy-portainer-agent.yml` -- playbook deploy Portainer Agent
- `playbooks/deploy-monitoring.yml` -- playbook deploy monitoring stack

## Akses service

- Portainer Agent: `https://<public-ip>:9001` dari Portainer Server central
- Grafana: `http://<public-ip>:3000`
- Prometheus: `http://<public-ip>:9090`

Grafana otomatis mendapat datasource Prometheus, datasource Loki, dan dashboard cAdvisor Docker Insights setelah `make ansible-dev-monitoring` berjalan.

```mermaid
flowchart LR
    Grafana["Grafana :3000"] --> PromDS["Datasource Prometheus\nuid: prometheus"]
    Grafana --> LokiDS["Datasource Loki\nuid: loki"]
    Grafana --> Dash["Dashboard\ncAdvisor Docker Insights"]
    Dash --> PromDS
    PromDS --> Prom["prometheus:9090\nDocker network internal"]
    LokiDS --> Loki["loki:3100\nDocker network internal"]
    Alloy["alloy\nDocker logs collector"] --> Loki
```

## Dokumentasi detail

Provider aktif:

- [docs/docs-aws/README.md](docs/docs-aws/README.md)

Workspace infra:

- [docs/docs-aws/dev/README.md](docs/docs-aws/dev/README.md)
- [docs/docs-aws/qa/README.md](docs/docs-aws/qa/README.md)
- [docs/docs-aws/prod/README.md](docs/docs-aws/prod/README.md)

Referensi konsep:

1. [docs/docs-aws/00-ansible-overview.md](docs/docs-aws/00-ansible-overview.md)
2. [docs/docs-aws/01-file-order-and-reading-flow.md](docs/docs-aws/01-file-order-and-reading-flow.md)
3. [docs/docs-aws/02-folder-structure.md](docs/docs-aws/02-folder-structure.md)
4. [docs/docs-aws/03-inventory-and-group-vars.md](docs/docs-aws/03-inventory-and-group-vars.md)
5. [docs/docs-aws/04-edit-workflow.md](docs/docs-aws/04-edit-workflow.md)
6. [docs/docs-aws/05-docker-and-compose-role.md](docs/docs-aws/05-docker-and-compose-role.md)
7. [docs/docs-aws/06-nvm-lts-role.md](docs/docs-aws/06-nvm-lts-role.md)
8. [docs/docs-aws/07-runbook-from-terraform-output.md](docs/docs-aws/07-runbook-from-terraform-output.md)
9. [docs/docs-aws/08-ansible-enhancement-checklist.md](docs/docs-aws/08-ansible-enhancement-checklist.md)
10. [docs/docs-aws/09-direct-service-access.md](docs/docs-aws/09-direct-service-access.md)
11. [docs/docs-aws/10-playbooks-roles-and-jinja-templates.md](docs/docs-aws/10-playbooks-roles-and-jinja-templates.md)
12. [docs/docs-aws/11-grafana-alerting-plan.md](docs/docs-aws/11-grafana-alerting-plan.md)
13. [docs/docs-aws/12-vm-baseline-hardening.md](docs/docs-aws/12-vm-baseline-hardening.md)

Provider coming soon:

- [docs/digitalocean/README.md](docs/digitalocean/README.md)
