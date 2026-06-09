# Terraform Docs

Dokumentasi visual untuk layer Terraform di project ini: workspace, env tfvars, resource AWS, security group, outputs, dan handoff ke Ansible.

## Gambaran besar

```mermaid
flowchart LR
    TF["Terraform\nprovision AWS infra"] --> OUT["outputs.tf\npublic_ips, instance_ids, security_group_id"]
    OUT --> INV["ansible/inventory/hosts\ncopy public IP manual"]
    INV --> ANS["Ansible\nbootstrap host"]
    ANS --> APP["Docker Compose workloads\nplaybook terpisah"]
```

Terraform hanya membuat infrastruktur AWS. Install Docker, Docker Compose, NVM, dan app stack dilakukan oleh Ansible setelah instance tersedia.

## Workspace dan env tfvars

```mermaid
flowchart TB
    CMD["make terraform-<env>-plan/apply\nworkspace + envs/<env>.tfvars"]

    CMD --> DEV["workspace: dev\nstate dev"]
    CMD --> QA["workspace: qa\nstate qa"]
    CMD --> PROD["workspace: prod\nstate prod"]

    DEV --> DEVVARS["envs/dev.tfvars\ncount 1, c7i-flex.large\nextra ports 3000/9090/9001\nenable_eip = true"]
    QA --> QAVARS["envs/qa.tfvars\ncount 2, t3.micro\nextra ports 3000/9090\nenable_eip = false"]
    PROD --> PRODVARS["envs/prod.tfvars\ncount 3, t3.micro\nextra ports kosong\nenable_eip = true"]
```

Catatan penting:

```text
workspace = pemisah state
tfvars    = nilai konfigurasi environment
```

Jadi selalu pair. Jalur utama repo ini memakai Makefile:

```bash
make terraform-dev-plan
make terraform-dev-apply
```

## Resource yang dibuat `terraform apply`

```mermaid
flowchart TB
    subgraph AWS["AWS us-east-1 / default VPC"]
      VPC["data.aws_vpc.default\nlookup default VPC"]
      SG["aws_security_group.web_ssh\nSSH + HTTP + HTTPS + extra ingress"]
      EC2["aws_instance.basic_ec2[count]\nUbuntu EC2 public IP"]
      EIP["aws_eip.basic_ec2[count]\noptional jika enable_eip=true"]
      ASSOC["aws_eip_association.basic_ec2[count]\noptional association"]
    end

    VPC --> SG
    SG --> EC2
    EIP --> ASSOC
    ASSOC --> EC2

    EC2 --> O1["output: instance_ids"]
    EC2 --> O2["output: public_ips"]
    SG --> O3["output: security_group_id"]
    EIP --> O4["output: eip_allocation_ids"]
    EIP --> O5["output: eip_public_ips"]
```

Terraform berhenti di provisioning infra. Terraform **tidak** install OS packages, Docker, Docker Compose, NVM, database, atau aplikasi.

## Security group: inbound dan outbound

```mermaid
flowchart LR
    Internet["Internet / source CIDR"]
    SG["aws_security_group.web_ssh"]
    EC2["EC2 instance"]
    Out["0.0.0.0/0\nall outbound"]

    Internet -->|"22/tcp SSH\nssh_cidr_blocks"| SG
    Internet -->|"80/tcp HTTP\nhttp_cidr_blocks"| SG
    Internet -->|"443/tcp HTTPS\nhttps_cidr_blocks"| SG
    Internet -.->|"extra_ingress_rules\nlab/debug ports dari tfvars"| SG

    SG --> EC2
    EC2 -->|"egress: protocol -1\nall ports"| Out
```

### Static inbound utama

```text
22/tcp  SSH
80/tcp  HTTP
443/tcp HTTPS
```

### Dynamic extra ingress untuk lab

`extra_ingress_rules` dipakai untuk membuka port tambahan dari tfvars tanpa mengubah `main.tf`.

Di `dev`, port lab saat ini mencakup:

```text
3000        Grafana UI
9090        Prometheus UI
9001        Portainer Agent
```

Posture terbaru per workspace:

```mermaid
flowchart LR
    DEV["dev\n3000, 9090, 9001"] --> DMEAN["eksperimen/debug"]
    QA["qa\n3000, 9090"] --> QMEAN["validasi observability"]
    PROD["prod\nextra_ingress_rules = []"] --> PMEAN["hanya default SSH/HTTP/HTTPS"]
```

Detail lengkap lihat:

```text
11-workspace-network-posture.md
```

## Handoff Terraform ke Ansible

```mermaid
sequenceDiagram
    participant User
    participant TF as Terraform
    participant AWS
    participant INV as ansible/inventory/hosts
    participant ANS as Ansible
    participant EC2

    User->>TF: terraform apply -var-file=envs/dev.tfvars
    TF->>AWS: create SG, EC2, optional EIP
    AWS-->>TF: instance public IP
    TF-->>User: terraform output public_ips
    User->>INV: paste public IP ke group [dev]
    User->>ANS: ansible-playbook site.yml --limit dev
    ANS->>EC2: OS baseline, security updates, SSH hardening, swap, Docker, Compose, optional NVM
```

`ansible/inventory/hosts` adalah sumber IP runtime untuk target SSH Ansible.

## Bootstrap host oleh Ansible

```mermaid
flowchart TB
    Fresh["Fresh EC2 Ubuntu\nsetelah terraform apply"]
    Baseline["roles: os_baseline + unattended_upgrades\npackages, timezone, security updates"]
    Hardening["roles: ssh_hardening + swap\nkey-based SSH, no root/password login, swapfile"]
    DockerRole["role: docker\nca-certificates, curl, gnupg\ndocker-ce, docker-ce-cli, containerd.io"]
    ComposeRole["role: compose\ndocker-compose-plugin"]
    NvmRole["role: nvm_lts\noptional NVM + Node.js LTS"]
    Ready["Host siap menjalankan\nDocker Compose workloads"]
    Apps["App stacks\nPortainer Agent / Monitoring\nplaybook terpisah"]

    Fresh --> Baseline
    Baseline --> Hardening
    Hardening --> DockerRole
    DockerRole --> ComposeRole
    ComposeRole --> NvmRole
    NvmRole --> Ready
    Ready -.-> Apps
```

Ansible `site.yml` hanya bootstrap host dasar. App/container stack seperti Portainer Agent, Grafana, dan Prometheus dijalankan lewat playbook terpisah.

## FAQ cepat

### Terraform bikin apa?

Terraform membuat resource AWS:

- default VPC lookup
- security group
- EC2 instance
- optional Elastic IP
- optional EIP association
- outputs untuk IP/id/resource penting

### Terraform tidak install apa?

Terraform tidak install software di dalam host:

- tidak install Docker
- tidak install Docker Compose
- tidak install NVM/Node
- tidak deploy container/app
- tidak setup Grafana/Prometheus/Portainer Agent

### Ansible `site.yml` install apa?

Ansible `site.yml` install bootstrap dasar:

- OS baseline packages dari `os_baseline_packages`
- timezone dan time sync
- unattended security upgrades
- SSH hardening: password login off, root login off, public key auth on
- swapfile jika `swap_enabled=true`
- prerequisite Docker: `ca-certificates`, `curl`, `gnupg`
- Docker Engine: `docker-ce`, `docker-ce-cli`, `containerd.io`
- Docker Compose plugin: `docker-compose-plugin`
- optional NVM + Node.js LTS jika `install_nvm_lts=true`

### Apakah ada aplikasi atau utils host lain selain Docker, Compose, dan NVM?

Ada package prerequisite untuk Docker:

```text
ca-certificates
curl
gnupg
```

Itu bukan app workload, hanya pendukung install Docker repository. Selain itu, `site.yml` tidak menginstall aplikasi host lain.

### Kapan Portainer Agent, Grafana, dan Prometheus dibuat?

Mereka bukan bagian dari Terraform dan bukan bagian dari `site.yml`.

Mereka dijalankan via playbook Ansible terpisah, misalnya:

```bash
ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev
ansible-playbook playbooks/deploy-monitoring.yml --limit dev
```

## Start Here

1. [00-overview.md](00-overview.md)
2. [01-file-order-and-reading-flow.md](01-file-order-and-reading-flow.md)
3. [02-folder-structure.md](02-folder-structure.md)
4. [03-edit-workflow.md](03-edit-workflow.md)
5. [04-instance-scaling-with-count.md](04-instance-scaling-with-count.md)
6. [05-aws-profile-and-credentials.md](05-aws-profile-and-credentials.md)
7. [06-variables-vs-tfvars-example.md](06-variables-vs-tfvars-example.md)
8. [07-elastic-ip-enable-flag.md](07-elastic-ip-enable-flag.md)
9. [08-ec2-enhancement-checklist.md](08-ec2-enhancement-checklist.md)
10. [09-docker-service-ports-and-test-cases.md](09-docker-service-ports-and-test-cases.md)
11. [10-dev-workspace-current-config.md](10-dev-workspace-current-config.md)
12. [11-workspace-network-posture.md](11-workspace-network-posture.md)
13. [12-cloudflare-dns-automation.md](12-cloudflare-dns-automation.md)
14. [13-terraform-makefile-targets.md](13-terraform-makefile-targets.md)

## Scope

Folder ini fokus ke:

- cara baca alur file Terraform
- cara edit dan scaling instance
- cara membedakan network posture dev, qa, dan prod
- credential/profile AWS CLI
- best practice variabel (`variables.tf` vs `terraform.tfvars.example`)
- hubungan Terraform output dengan Ansible inventory
- batas jelas antara provisioning infra dan bootstrap host

Untuk layer Ansible, baca:

```text
../../ansible/docs/README.md
```
