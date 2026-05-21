# 08 - EC2 Enhancement Checklist

## Tujuan

Checklist enhancement setelah baseline EC2 + multi-env stabil.
Fokus: security, operasional, reliability, cost.

---

## 1) Access admin lebih aman (prioritas tinggi)

- [ ] Migrasi dari SSH publik ke **AWS Systems Manager Session Manager**
- [ ] Atau pakai **EC2 Instance Connect Endpoint (EICE)**
- [ ] Batasi `ssh_cidr_blocks` (jangan `0.0.0.0/0` untuk non-lab)

Dampak:
- Turun attack surface dari internet
- Audit akses lebih rapi

---

## 2) Hardening network

- [ ] Pisah security group per role kalau policy mulai beda
- [ ] Kurangi inbound 80/443 kalau belum dipakai
- [ ] Pertimbangkan private subnet + ALB/NLB bila service mulai produksi

Dampak:
- Blast radius jaringan lebih kecil
- Rule firewall lebih terkontrol

---

## 3) Observability minimum

- [ ] Install/enable CloudWatch Agent (CPU, memory, disk)
- [ ] Standard log shipping untuk aplikasi
- [ ] Alarm minimum: CPU tinggi, disk hampir penuh, status check fail

Dampak:
- Incident lebih cepat ketahuan
- Baseline metrik siap buat tuning

---

## 4) Backup dan recovery

- [ ] Snapshot policy untuk root volume penting
- [ ] AMI baking/versioning untuk restore cepat
- [ ] Dokumen runbook recovery sederhana

Dampak:
- RTO/RPO lebih masuk akal
- Recovery lebih repeatable

---

## 5) Cost guardrail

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
    A[Access hardening] --> B[Network hardening]
    B --> C[Observability]
    C --> D[Backup/Recovery]
    D --> E[Cost optimization]
    E --> F[Workflow safety & scale ops]
```

## Rekomendasi urutan eksekusi

1. Access admin aman (SSM/EICE)
2. Network hardening minimum
3. Observability + alert
4. Backup/recovery
5. Cost guardrail
6. Makefile guardrail workflow
