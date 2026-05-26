# Ansible untuk Provider DigitalOcean

Coming soon.

## Rencana

```mermaid
flowchart TB
    subgraph AWS["Current: AWS"]
      TF_AWS["Terraform AWS provider\nEC2, SG, VPC"]
      ANS_AWS["Ansible\nbootstrap + deploy"]
      EC2["EC2 Ubuntu\nDocker workloads"]
    end

    subgraph DO["Future: DigitalOcean"]
      TF_DO["Terraform DO provider\nDroplet, Firewall"]
      ANS_DO["Ansible\nbootstrap + deploy"]
      Droplet["Droplet\nDocker workloads"]
    end

    TF_AWS --> ANS_AWS --> EC2
    TF_DO --> ANS_DO --> Droplet
```

## Kenapa DigitalOcean?

- Harga lebih murah untuk lab kecil
- Droplet provisioning lebih simpel
- OS pilihan lebih fleksibel (Ubuntu, Debian, AlmaLinux, dll)
- Terraform punya provider resmi

## Yang berubah di Terraform

```text
AWS: provider "aws" -> EC2, Security Group, VPC
DO:  provider "digitalocean" -> Droplet, Firewall, VPC
```

## Yang tetap sama di Ansible

```text
Roles: docker, compose, nvm_lts, portainer_agent, monitoring_stack
Playbooks: site.yml, deploy-portainer-agent.yml, deploy-monitoring.yml
Templates: docker-compose.yml.j2, prometheus.yml.j2
```

Ansible tidak peduli provider. Selama server bisa SSH dan OS didukung, role bisa dipakai ulang.

Bedanya hanya:
- Inventory: IP Droplet bukan IP EC2
- `ansible_user`: bisa `root` bukan `ubuntu` tergantung OS
- `docker_apt_arch`: bisa beda kalau pakai ARM Droplet
