# AWS IaC Lab

AWS Infrastructure as Code sandbox menggunakan Terraform. Project ini memprovisi EC2 instance Ubuntu 26.04 Resolute di AWS dengan security group yang mengizinkan SSH, HTTP, dan HTTPS.

## Arsitektur

```mermaid
graph TB
    subgraph AWS["AWS Cloud (us-east-1)"]
        subgraph VPC["Default VPC"]
            SG["Security Group<br/>basic-ec2-web-ssh"]
            EC2["EC2 Instance<br/>Ubuntu 26.04 Resolute<br/>t3.micro"]
        end
    end

    INTERNET["Internet<br/>0.0.0.0/0"] -->|"SSH :22"| SG
    INTERNET -->|"HTTP :80"| SG
    INTERNET -->|"HTTPS :443"| SG
    SG --> EC2
    EC2 -->|"All outbound"| INTERNET

    style AWS fill:#FF9900,color:#000
    style VPC fill:#1a1a2e,color:#fff
    style SG fill:#e74c3c,color:#fff
    style EC2 fill:#2ecc71,color:#fff
    style INTERNET fill:#3498db,color:#fff
```

## Flow File Terraform

```mermaid
flowchart TB
    subgraph READ["Urutan Baca File"]
        direction TB
        R1["1. variables.tf<br/>Definisi variabel<br/>(nama, tipe, default)"]
        R2["2. terraform.tfvars<br/>Nilai variabel<br/>(region, ami, instance_type)"]
        R3["3. main.tf<br/>Resource AWS<br/>(provider, SG, EC2)"]
        R4["4. outputs.tf<br/>Output hasil<br/>(IP, ID, SG)"]
        R1 --> R2 --> R3 --> R4
    end

    subgraph DEPEND["Dependency Antar File"]
        direction LR
        VAR["variables.tf<br/><i>definisi var</i>"] -->|"var.aws_region<br/>var.ami_id<br/>var.instance_type<br/>dll"| MAIN["main.tf<br/><i>reference var.*</i>"]
        TFVARS["terraform.tfvars<br/><i>isi nilai var</i>"] -->|"auto-load<br/>nilai variabel"| VAR
        MAIN --> OUT["outputs.tf<br/><i>output hasil</i>"]
    end

    subgraph EXTERNAL["External Dependency"]
        direction LR
        CRED["~/.aws/credentials<br/><i>access_key, secret_key</i>"]
        CONF["~/.aws/config<br/><i>region, output</i>"]
        CRED -->|"AWS_PROFILE"| MAIN
        CONF -->|"AWS_PROFILE"| MAIN
    end

    READ ~~~ DEPEND
    DEPEND ~~~ EXTERNAL

    style R1 fill:#e74c3c,color:#fff
    style R2 fill:#f39c12,color:#000
    style R3 fill:#2ecc71,color:#fff
    style R4 fill:#3498db,color:#fff
    style VAR fill:#e74c3c,color:#fff
    style TFVARS fill:#f39c12,color:#000
    style MAIN fill:#2ecc71,color:#fff
    style OUT fill:#3498db,color:#fff
    style CRED fill:#9b59b6,color:#fff
    style CONF fill:#8e44ad,color:#fff
```

### Urutan edit file kalau mau ubah infra

```mermaid
flowchart LR
    START["Mau ubah infra?"] --> Q1{"Ubah apa?"}

    Q1 -->|"Ganti spek EC2<br/>(type, ami, disk, dll)"| A["Edit<br/>terraform.tfvars"]
    Q1 -->|"Tambah resource baru<br/>(RDS, S3, dll)"| B["Edit<br/>main.tf"]
    Q1 -->|"Tambah variabel baru"| C1["Edit<br/>variables.tf"]
    C1 --> C2["Edit<br/>terraform.tfvars"]
    C2 --> C3["Edit<br/>main.tf"]
    Q1 -->|"Tambah output baru"| D["Edit<br/>outputs.tf"]

    A --> FMT["terraform fmt"]
    B --> FMT
    C3 --> FMT
    D --> FMT

    FMT --> VAL["terraform validate"]
    VAL --> PLAN["terraform plan"]
    PLAN -->|"review"| APPLY["terraform apply"]

    style START fill:#1abc9c,color:#fff
    style Q1 fill:#f39c12,color:#000
    style A fill:#f39c12,color:#000
    style B fill:#2ecc71,color:#fff
    style C1 fill:#e74c3c,color:#fff
    style C2 fill:#f39c12,color:#000
    style C3 fill:#2ecc71,color:#fff
    style D fill:#3498db,color:#fff
    style FMT fill:#95a5a6,color:#fff
    style VAL fill:#95a5a6,color:#fff
    style PLAN fill:#3498db,color:#fff
    style APPLY fill:#2ecc71,color:#fff
```

### Contoh edit: ubah instance type

```mermaid
flowchart LR
    A["Buka<br/>terraform.tfvars"] --> B["Ubah<br/>instance_type = t3.small"]
    B --> C["terraform fmt"]
    C --> D["terraform validate"]
    D --> E["terraform plan"]
    E -->|"Plan: 1 to change"| F["terraform apply"]
    F -->|"yes"| G["EC2 updated<br/>t3.micro → t3.small"]

    style A fill:#f39c12,color:#000
    style B fill:#e67e22,color:#fff
    style C fill:#95a5a6,color:#fff
    style D fill:#95a5a6,color:#fff
    style E fill:#3498db,color:#fff
    style F fill:#2ecc71,color:#fff
    style G fill:#27ae60,color:#fff
```

### Contoh edit: tambah variabel baru

```mermaid
flowchart LR
    subgraph "Step 1: Definisikan variabel"
        A1["variables.tf<br/>+ variable 'enable_monitoring'"]
    end

    subgraph "Step 2: Beri nilai"
        B1["terraform.tfvars<br/>+ enable_monitoring = true"]
    end

    subgraph "Step 3: Pakai di resource"
        C1["main.tf<br/>+ reference var.enable_monitoring"]
    end

    subgraph "Step 4: Deploy"
        D1["fmt → validate → plan → apply"]
    end

    A1 --> B1 --> C1 --> D1

    style A1 fill:#e74c3c,color:#fff
    style B1 fill:#f39c12,color:#000
    style C1 fill:#2ecc71,color:#fff
    style D1 fill:#3498db,color:#fff
```

## Lifecycle Terraform

```mermaid
flowchart TD
    FMT["terraform fmt"] --> INIT["terraform init"]
    INIT --> VAL["terraform validate"]
    VAL --> PLAN["terraform plan"]
    PLAN -->|"review output"| APPLY["terraform apply"]
    APPLY -->|"ketik yes"| AWS["AWS Resources Created"]

    APPLY -->|"ketik no"| CANCEL["Dibatalkan"]

    AWS --> DESTROY["terraform destroy"]

    style FMT fill:#95a5a6,color:#fff
    style INIT fill:#f39c12,color:#000
    style VAL fill:#e67e22,color:#fff
    style PLAN fill:#3498db,color:#fff
    style APPLY fill:#2ecc71,color:#fff
    style AWS fill:#FF9900,color:#000
    style DESTROY fill:#e74c3c,color:#fff
```

## Struktur File

```
aws-iac-lab/
├── README.md                        # Dokumentasi ini
├── CLAUDE.md                        # Context untuk Claude Code
├── .gitignore
└── terraform/
    ├── main.tf                      # Resource AWS (EC2, Security Group)
    ├── variables.tf                 # Definisi variabel
    ├── outputs.tf                   # Output setelah apply
    ├── terraform.tfvars             # Nilai variabel lokal (gitignored)
    ├── terraform.tfvars.example     # Contoh nilai variabel
    └── .terraform.lock.hcl          # Lock provider version
```

## Prasyarat

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.6.0
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) terinstall
- AWS credential sudah dikonfigurasi

## Setup AWS Credential

### Cek profile yang tersedia

```bash
aws configure list-profiles
```

### Buat profile baru

```bash
aws configure --profile aws-iac-lab
```

Input:

```
AWS Access Key ID: <access_key>
AWS Secret Access Key: <secret_key>
Default region name: us-east-1
Default output format: json
```

### Test credential

```bash
AWS_PROFILE=aws-iac-lab aws sts get-caller-identity
```

Kalau sukses, outputnya:

```json
{
    "UserId": "AIDA...",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/username"
}
```

### Set profile permanen (opsional)

Supaya tidak perlu tulis `AWS_PROFILE=...` setiap kali:

```bash
echo 'export AWS_PROFILE=aws-iac-lab' >> ~/.zshrc
source ~/.zshrc
```

## Setup Project

### 1. Clone & masuk folder

```bash
git clone <repo-url>
cd aws-iac-lab
```

### 2. Copy contoh variabel

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

### 3. Edit variabel sesuai kebutuhan

```bash
nano terraform/terraform.tfvars
```

### 4. Init Terraform

```bash
cd terraform
terraform init
```

## Command Dasar

Semua command dijalankan dari folder `terraform/`:

```bash
cd terraform
```

| Command | Fungsi |
|---------|--------|
| `terraform fmt` | Format file `.tf` biar rapi |
| `terraform init` | Download provider, init backend |
| `terraform validate` | Cek syntax dan struktur valid |
| `terraform plan` | Preview perubahan tanpa apply |
| `terraform apply` | Apply perubahan ke AWS |
| `terraform destroy` | Hapus semua resource |
| `terraform output` | Lihat output (IP, ID, dll) |
| `terraform show` | Lihat state resource saat ini |

### Contoh penggunaan

```bash
# Format + validasi
terraform fmt
terraform validate

# Preview apa yang akan dibuat
terraform plan

# Apply (akan minta konfirmasi ketik "yes")
terraform apply

# Apply tanpa konfirmasi (hati-hati)
terraform apply -auto-approve

# Hapus semua resource
terraform destroy

# Lihat public IP setelah apply
terraform output public_ip
```

### Dengan profile AWS spesifik

```bash
AWS_PROFILE=personal terraform plan
AWS_PROFILE=personal terraform apply
```

## Command Advance

### Target resource tertentu

```bash
# Hanya apply EC2, tanpa security group
terraform apply -target=aws_instance.basic_ec2

# Hanya destroy security group
terraform destroy -target=aws_security_group.web_ssh
```

### Refresh state

```bash
# Sinkronkan state dengan AWS real
terraform refresh
```

### Import resource yang sudah ada

```bash
terraform import aws_instance.basic_ec2 i-0abcd1234efgh5678
```

### Plan ke file

```bash
terraform plan -out=tfplan
terraform apply tfplan
```

### Workspace (multi environment)

```bash
terraform workspace new staging
terraform workspace new production
terraform workspace list
terraform workspace select staging
terraform apply
```

### Debug

```bash
TF_LOG=DEBUG terraform apply 2>tf-debug.log
```

## Variabel Infra

Semua nilai infra bisa diubah di `terraform/terraform.tfvars` tanpa edit file `.tf`.

### File: `terraform/terraform.tfvars`

```hcl
aws_region          = "us-east-1"
ami_id              = "ami-091138d0f0d41ff90"
instance_type       = "t3.micro"
key_name            = "your-aws-key-pair"
instance_name       = "basic-ec2"
security_group_name = "basic-ec2-web-ssh"
ssh_cidr_blocks     = ["0.0.0.0/0"]
http_cidr_blocks    = ["0.0.0.0/0"]
https_cidr_blocks   = ["0.0.0.0/0"]
root_volume_size    = 16
root_volume_type    = "gp3"
```

### Referensi Variabel

| Variabel | Tipe | Default | Deskripsi |
|----------|------|---------|-----------|
| `aws_region` | string | `us-east-1` | AWS region |
| `ami_id` | string | `ami-091138d0f0d41ff90` | AMI ID Ubuntu 26.04 Resolute |
| `instance_type` | string | `t3.micro` | Tipe instance EC2 |
| `key_name` | string | `your-aws-key-pair` | Nama SSH key pair di AWS |
| `instance_name` | string | `basic-ec2` | Tag Name instance |
| `security_group_name` | string | `basic-ec2-web-ssh` | Nama security group |
| `ssh_cidr_blocks` | list | `["0.0.0.0/0"]` | CIDR allowed untuk SSH |
| `http_cidr_blocks` | list | `["0.0.0.0/0"]` | CIDR allowed untuk HTTP |
| `https_cidr_blocks` | list | `["0.0.0.0/0"]` | CIDR allowed untuk HTTPS |
| `root_volume_size` | number | `16` | Ukuran root volume (GB) |
| `root_volume_type` | string | `gp3` | Tipe root volume |

### Contoh: Upgrade instance ke t3.small

Edit `terraform/terraform.tfvars`:

```hcl
instance_type = "t3.small"
```

Lalu:

```bash
terraform plan    # cek perubahan
terraform apply   # apply
```

### Contoh: Restricte SSH ke IP tertentu

Edit `terraform/terraform.tfvars`:

```hcl
ssh_cidr_blocks = ["203.0.113.50/32", "10.0.0.0/8"]
```

### Contoh: Ganti region

Edit `terraform/terraform.tfvars`:

```hcl
aws_region = "ap-southeast-1"
```

**Penting:** AMI itu region-specific. Kalau ganti region, harus ganti `ami_id` juga. Cari AMI yang sesuai:

```bash
aws ec2 describe-images \
  --region ap-southeast-1 \
  --owners 099720109477 \
  --filters "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-*26.04*amd64*server*" "Name=state,Values=available" \
  --query 'sort_by(Images, &CreationDate)[-1].[ImageId,Name]' \
  --output text
```

### Contoh: Tambah storage

Edit `terraform/terraform.tfvars`:

```hcl
root_volume_size = 30
root_volume_type = "gp3"
```

## Output Setelah Apply

| Output | Deskripsi |
|--------|-----------|
| `instance_id` | ID instance EC2 |
| `public_ip` | Public IP address |
| `security_group_id` | ID security group |

```bash
terraform output
terraform output public_ip
```

## SSH ke Instance

Setelah apply sukses:

```bash
ssh -i ~/.ssh/your-aws-key-pair.pem ubuntu@$(cd terraform && terraform output -raw public_ip)
```

## Resource Spec Diagram

```mermaid
graph TB
    subgraph EC2["EC2 Instance"]
        AMI["AMI: ami-091138d0f0d41ff90<br/>Ubuntu 26.04 Resolute amd64"]
        TYPE["Type: t3.micro<br/>2 vCPU / 1 GB RAM"]
        DISK["Root Disk: 16 GB gp3"]
        NET["Public IP: Yes"]
        KEY["Key Pair: your-aws-key-pair"]
    end

    subgraph SG["Security Group: basic-ec2-web-ssh"]
        IN1["IN  SSH   :22  tcp  0.0.0.0/0"]
        IN2["IN  HTTP  :80  tcp  0.0.0.0/0"]
        IN3["IN  HTTPS :443 tcp  0.0.0.0/0"]
        OUT1["OUT All   :0   all  0.0.0.0/0"]
    end

    SG --> EC2

    style EC2 fill:#2ecc71,color:#fff
    style SG fill:#e74c3c,color:#fff
    style AMI fill:#27ae60,color:#fff
    style TYPE fill:#27ae60,color:#fff
    style DISK fill:#27ae60,color:#fff
    style NET fill:#27ae60,color:#fff
    style KEY fill:#27ae60,color:#fff
    style IN1 fill:#c0392b,color:#fff
    style IN2 fill:#c0392b,color:#fff
    style IN3 fill:#c0392b,color:#fff
    style OUT1 fill:#c0392b,color:#fff
```

## Keamanan

- `terraform.tfvars` di-ignore git, jangan commit.
- Jangan taruh AWS access key/secret di file `.tf` atau `.tfvars`.
- Credential hanya di `~/.aws/credentials`.
- SSH ingress `0.0.0.0/0` terbuka lebar. Untuk production, restrict ke IP spesifik.
- Selalu `terraform plan` sebelum `terraform apply`.
- `terraform destroy` akan menghapus semua resource dan data di dalamnya.
