# 08 - EC2 Enhancement Checklist

## Tujuan

Checklist enhancement setelah baseline EC2 + multi-env stabil.
Fokus: security, operasional, reliability, cost.

---

## 1) Access admin lebih aman

- [x] Pakai `ssh_cidr_blocks` sebagai kontrol source CIDR SSH per environment
- [ ] Batasi `ssh_cidr_blocks` lebih ketat untuk non-lab saat IP admin stabil
- [ ] Pending: AWS Systems Manager Session Manager dan IAM instance profile

Dampak:
- Source SSH lebih eksplisit per environment
- Jalur migrasi ke SSM tetap terbuka tanpa diimplementasikan dulu

---

## 2) Root volume baseline

- [x] Root volume memakai variable `root_volume_size` dan `root_volume_type`
- [x] Root volume size eksplisit per env: `dev=16`, `qa=16`, `prod=32` GiB
- [x] Root volume encryption dikontrol via `root_volume_encrypted`
- [x] Root volume delete behavior dikontrol via `root_volume_delete_on_termination`
- [x] Root volume punya tag `Name` dan `Environment`

Dampak:
- Storage posture lebih eksplisit
- Volume lebih mudah dilacak di AWS Console

---

## 3) Hardening network

- [ ] Pisah security group per role kalau policy mulai beda
- [ ] Kurangi inbound 80/443 kalau belum dipakai
- [ ] Pertimbangkan private subnet + ALB/NLB bila service mulai produksi

Dampak:
- Blast radius jaringan lebih kecil
- Rule firewall lebih terkontrol

---

## Out of scope saat ini

Item berikut tidak masuk rencana implementasi saat ini:

- EBS snapshot / backup policy
- CloudWatch logging/metrics foundation
- Route53 DNS, karena domain dikelola Cloudflare

---

## 4) Cost guardrail

- [ ] Tagging wajib (`Environment`, `Owner`, `Project`, `CostCenter`)
- [ ] Budget alert per account/env
- [ ] Review tipe instance berkala (rightsizing)
- [ ] EIP hanya dipakai env yang butuh IP statis

Dampak:
- Biaya lebih predictable
- Resource idle lebih cepat kelihatan

---

## 6) Terraform workflow safety

- [ ] Wajib pairing `workspace` + `-var-file`
- [ ] Hindari `terraform plan/apply` polos di multi-env
- [ ] Tambah wrapper command (Makefile) saat siap implement plan 2

Dampak:
- Cegah env ketuker
- Operasi tim lebih konsisten

---

## Dependency ringkas

```mermaid
flowchart TB
    A[Access hardening] --> B[Root volume baseline]
    B --> C[Network hardening]
    C --> D[Cost optimization]
    D --> E[Workflow safety & scale ops]
```

## Rekomendasi urutan eksekusi

1. SSH CIDR posture via `ssh_cidr_blocks`
2. Root volume encryption/delete behavior
3. Network hardening minimum
4. Cost guardrail
5. Makefile guardrail workflow
6. Pending: SSM/IAM setelah alurnya dipahami
