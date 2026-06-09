# PRD: AWS VM Baseline Hardening & Operability

## Purpose

Meningkatkan setup VM AWS di repo ini dari sekadar provision EC2 + bootstrap monitoring menjadi baseline instance yang lebih aman, operable, dan production-like untuk lab multi-environment.

Fokus dokumen ini adalah **provider AWS**. Nantinya saat provider lain seperti DigitalOcean, GCP, atau Azure ditambahkan, item yang bersifat cloud/provider-specific harus dipisahkan dari baseline OS yang bisa dipakai ulang oleh Ansible.

## Current Context

Saat ini repo sudah memiliki:

- Terraform AWS untuk provision EC2 di `us-east-1`.
- Multi-workspace environment: `dev`, `qa`, `prod`.
- Security group dengan SSH/HTTP/HTTPS public dan `extra_ingress_rules` per environment.
- Optional Elastic IP per instance.
- Ansible bootstrap untuk Docker, Docker Compose, NVM LTS, Portainer Agent, dan monitoring stack.
- Monitoring stack berbasis Grafana, Prometheus, Node Exporter, cAdvisor, Loki, dan Grafana Alloy.
- Prometheus native alert rules tanpa Alertmanager; Alertmanager tidak masuk scope implementasi saat ini.

Setup ini sudah valid sebagai lab observability, tetapi masih bisa ditingkatkan pada area:

- akses administratif instance,
- OS hardening,
- AWS-native management,
- exposure service publik,
- alert routing.

## Goals

1. Membuat AWS EC2 lebih aman untuk diakses dan dioperasikan.
2. Memisahkan tanggung jawab antara Terraform dan Ansible secara jelas.
3. Menjaga desain tetap AWS-specific untuk layer cloud, tapi reusable untuk layer OS/bootstrap.
4. Menyiapkan pola yang nantinya mudah diadaptasi ke provider lain.
5. Tetap cocok untuk lab kecil berbasis `t3.micro` dan tidak over-engineered.

## Non-Goals

- Tidak mengubah repo menjadi production-grade platform penuh.
- Tidak langsung menambahkan multi-cloud implementation.
- Tidak langsung mengganti monitoring stack existing.
- Tidak langsung expose semua service via domain publik.
- Tidak menjalankan `terraform apply` atau aksi cloud-impacting tanpa review eksplisit.

## Explicitly Out of Scope

Item berikut tidak perlu dibuat, dipasang, atau dijalankan dalam plan ini:

- UFW host firewall role.
- Alertmanager dan alert notification routing.
- Reverse proxy role.
- TLS automation.
- EBS snapshot / backup policy.
- CloudWatch logging/metrics foundation.

Jika salah satu item ini dibutuhkan di masa depan, harus dibuka sebagai scope baru secara eksplisit.

## Design Principle

Pisahkan menjadi dua kategori utama:

1. **Terraform update**
   - Semua resource dan konfigurasi yang AWS/provider-specific.
   - Contoh: security group, EBS root volume, IAM role, instance profile, SSM, dan DNS bila provider DNS dikelola di cloud terkait.

2. **Ansible update**
   - Semua konfigurasi yang terjadi di dalam guest OS/VM.
   - Harus dibuat semaksimal mungkin reusable lintas provider.
   - Contoh: package baseline, SSH hardening, swap, unattended upgrades, Docker host hardening.

## Terraform Update Scope

### 1. SSH ingress posture

**Status:** existing SSH masih terbuka `0.0.0.0/0`.

**Update Terraform:**

- Tambahkan variable `allowed_ssh_cidrs`.
- Gunakan `allowed_ssh_cidrs` untuk ingress SSH port `22`.
- Default bisa tetap longgar untuk lab/dev jika memang diinginkan, tapi `qa` dan `prod` harus lebih ketat.
- Pertimbangkan environment posture:
  - `dev`: boleh `0.0.0.0/0` untuk eksperimen, tapi lebih baik IP pribadi user.
  - `qa`: batasi ke IP/VPN/admin CIDR.
  - `prod`: ideally tidak expose SSH publik; gunakan SSM.

**Why Terraform:** Security Group adalah AWS resource, jadi harus dikelola di Terraform.

### 2. EC2 IAM role and instance profile

**Status:** pending, jangan diimplementasikan dulu.

**Reason:** user belum ingin masuk ke setup IAM/instance profile sampai flow dan kebutuhan AWS IAM lebih jelas.

**Potential Terraform update later:**

- Buat IAM role untuk EC2.
- Buat instance profile.
- Attach instance profile ke `aws_instance.basic_ec2`.
- Minimal policy bila SSM jadi dipakai:
  - `AmazonSSMManagedInstanceCore` untuk AWS Systems Manager Session Manager.

**Why Terraform:** IAM role, policy attachment, dan instance profile adalah AWS-native resource.

### 3. AWS Systems Manager readiness

**Status:** pending, jangan diimplementasikan dulu.

**Reason:** user belum ingin masuk ke setup SSM karena masih perlu memahami IAM, instance profile, dan kebutuhan operasionalnya.

**Potential Terraform update later:**

- Pastikan instance punya IAM instance profile untuk SSM.
- Jika subnet private digunakan di masa depan, siapkan VPC endpoints untuk SSM:
  - `ssm`,
  - `ssmmessages`,
  - `ec2messages`.

**Potential Ansible update later:** install/enable SSM Agent bila AMI tidak menyediakannya.

**Why Terraform:** akses SSM membutuhkan IAM dan kadang VPC endpoints. Agent lifecycle bisa ditangani Ansible.

### 4. EBS root volume hygiene

**Existing:** root volume 16 GiB gp3.

**Update Terraform:**

- Pastikan root volume terenkripsi.
- Tambahkan variable untuk:
  - `root_volume_size`,
  - `root_volume_type`,
  - `root_volume_encrypted`,
  - optional `root_volume_delete_on_termination`.
- Tambahkan tag yang konsisten ke volume.

**Why Terraform:** EBS volume adalah AWS resource.

### 5. DNS with Cloudflare-managed domain

**Status:** pending, jangan diimplementasikan dulu.

**Reason:** domain user dikelola oleh Cloudflare, jadi DNS tidak cocok diasumsikan sebagai Route53/AWS-native resource.

**Potential Terraform update later:**

- Jika ingin DNS dikelola Terraform, gunakan provider Cloudflare, bukan Route53.
- Jadikan DNS optional dan terpisah dari AWS EC2 provisioning.
- Jika EIP aktif, DNS record bisa diarahkan ke EIP/public IP instance.

**Why pending:** butuh keputusan terpisah apakah repo ini akan mengelola DNS Cloudflare juga, atau DNS tetap manual di Cloudflare dashboard.

### 6. Security group refinement per environment

**Update Terraform:**

- Pertahankan `extra_ingress_rules`, tapi perketat default.
- Ideal posture:
  - `dev`: lab ports boleh dibuka sesuai kebutuhan.
  - `qa`: hanya Grafana `3000` dan Prometheus `9090` sesuai posture saat ini.
  - `prod`: hanya `80/443`, SSH via SSM/VPN, Prometheus tidak direct public.
- Tambahkan deskripsi rule yang jelas.

**Why Terraform:** network boundary utama AWS ada di Security Group.

## Ansible Update Scope

### 1. `os_baseline` role

**Purpose:** baseline OS untuk semua VM, reusable lintas provider.

**Tasks:**

- `apt update`.
- Install package dasar:
  - `curl`,
  - `wget`,
  - `git`,
  - `unzip`,
  - `jq`,
  - `htop`,
  - `ca-certificates`,
  - `gnupg`,
  - `lsof`,
  - `iproute2`,
  - `net-tools` bila masih dibutuhkan.
- Setup timezone.
- Pastikan time sync aktif.
- Setup hostname bila diperlukan.
- Configure locale bila diperlukan.

**Provider portability:** tinggi. Bisa dipakai untuk AWS, DigitalOcean, GCP, Azure selama OS Ubuntu/Debian-like.

### 2. `unattended_upgrades` role

**Purpose:** otomatis install security update.

**Tasks:**

- Install `unattended-upgrades`.
- Enable security updates.
- Configure auto cleanup.
- Configure reboot behavior secara eksplisit.
- Tambahkan variable untuk apakah auto reboot diaktifkan atau tidak.

**Recommendation:**

- `dev`: boleh auto reboot.
- `qa`: boleh scheduled reboot.
- `prod`: jangan auto reboot tanpa policy yang jelas; gunakan maintenance window.

**Provider portability:** tinggi.

### 3. `ssh_hardening` role

**Purpose:** harden SSH service dari sisi guest OS.

**Tasks:**

- Disable password authentication.
- Disable root login via SSH.
- Pastikan public key auth aktif.
- Optional configure SSH idle timeout.
- Optional restrict users/group yang boleh SSH.
- Restart/reload SSH secara aman.

**Caveat:** pastikan akses key-based sudah valid sebelum hardening diterapkan.

**Provider portability:** tinggi.

### 5. `swap` role

**Purpose:** membantu instance kecil seperti `t3.micro` menjalankan Docker + monitoring stack lebih stabil.

**Tasks:**

- Buat swapfile 1–2 GiB.
- Set permission swapfile.
- Enable swap.
- Persist di `/etc/fstab`.
- Configure `vm.swappiness` bila perlu.

**Recommendation:** mulai dengan 1 GiB untuk `t3.micro`, naikkan ke 2 GiB jika Prometheus/Grafana sering memory pressure.

**Provider portability:** tinggi.

### 6. `aws_ssm_agent` role

**Status:** pending, jangan diimplementasikan dulu.

**Reason:** role ini bergantung pada keputusan Terraform IAM role, instance profile, dan SSM readiness yang juga masih pending.

**Potential Ansible update later:**

- Check apakah SSM Agent sudah ada di AMI.
- Install jika belum ada.
- Enable dan start service.

**Provider portability:** rendah. Ini AWS-specific Ansible role.

**Placement recommendation:** tetap di Ansible, tapi beri naming jelas `aws_ssm_agent` agar tidak dikira generic.

## Responsibility Matrix

| Area | Terraform | Ansible | Notes |
|---|---|---|---|
| Security Group SSH CIDR | Yes | No | AWS network boundary |
| SSH daemon hardening | No | Yes | Guest OS config |
| IAM role / instance profile | Yes | No | AWS identity resource |
| SSM Agent install | Pending | Pending | Hold until IAM/SSM flow is understood |
| EBS encryption | Yes | No | AWS storage resource |
| OS packages | No | Yes | Reusable baseline |
| Unattended upgrades | No | Yes | Guest OS lifecycle |
| Swapfile | No | Yes | Guest OS config |
| Cloudflare DNS | Pending | No | Domain is Cloudflare-managed; do not assume Route53 |

## Recommended Implementation Phases

### Phase 1 — Core VM Baseline

**Terraform:**

- Add `allowed_ssh_cidrs`.
- Refine SSH security group rule.
- Add root volume encryption variables/tags if missing.

**Ansible:**

- Add `os_baseline` role.
- Add `unattended_upgrades` role.
- Add `ssh_hardening` role.
- Add `swap` role.

**Why first:** paling berdampak untuk security dan stability tanpa terlalu AWS-complex.

### Phase 2 — Pending AWS-Native Access

**Terraform:**

- Keep EC2 IAM role pending.
- Keep instance profile pending.
- Keep `AmazonSSMManagedInstanceCore` attachment pending.

**Ansible:**

- Keep `aws_ssm_agent` role pending.

**Why pending:** user belum ingin masuk ke setup IAM/SSM sampai alur dan kebutuhannya lebih jelas.

## Provider Portability Notes

Jika nanti provider lain ditambahkan:

### Tetap reusable di Ansible

Role berikut bisa dipakai lintas provider:

- `os_baseline`
- `unattended_upgrades`
- `ssh_hardening`
- `swap`

### Harus provider-specific

AWS-specific:

- IAM role / instance profile
- SSM Session Manager
- EBS root volume encryption
- DNS integration should use Cloudflare if managed by Terraform
- Security Group implementation

DigitalOcean equivalent nanti mungkin:

- Cloud Firewall
- Droplet tags
- DO monitoring agent
- Reserved IP
- Provider-native disk configuration, if needed later

GCP equivalent nanti mungkin:

- Service Account
- OS Login / IAP SSH
- Persistent Disk configuration
- Cloud Logging/Ops Agent, if needed later
- Firewall rules
- Cloud DNS

Azure equivalent nanti mungkin:

- Managed Identity
- Network Security Group
- Azure Monitor Agent, if needed later
- Disk encryption configuration
- Azure Bastion
- Azure DNS

## Top Recommended Next Items

1. **Terraform:** replace hardcoded/open SSH ingress with `allowed_ssh_cidrs` per environment.
2. **Terraform:** add/confirm root volume encryption variables.
3. **Ansible:** add `os_baseline` + `unattended_upgrades` roles.
4. **Ansible:** add `ssh_hardening` role.
5. **Ansible:** add `swap` role for small EC2 instances.
6. **Pending Terraform/Ansible:** IAM role, instance profile, and SSM Agent.
7. **Pending Terraform:** DNS integration via Cloudflare provider, not Route53.

## Validation Plan

### Terraform validation

Run from `terraform/`:

```bash
terraform fmt
terraform validate
AWS_PROFILE=personal terraform plan -var-file=envs/dev.tfvars
```

Do not run `terraform apply` without explicit confirmation.

### Ansible validation

Run from repo root:

```bash
make ansible-dev-syntax
make ansible-dev-ping
```

For role-level changes, run the relevant playbook against `dev` first before applying to `qa` or `prod`.

## Open Questions

1. Apakah SSH di `dev` tetap boleh public untuk lab, atau mulai dibatasi ke IP pribadi?
2. Apakah `prod` nanti benar-benar akan dipakai, atau hanya simulasi posture?
3. Kapan IAM role, instance profile, dan SSM mau dipelajari/diaktifkan?
4. Jika DNS ingin dikelola IaC, apakah repo ini boleh menambahkan Terraform provider Cloudflare?
