# 00 - Overview

## Tujuan

Terraform di repo ini membuat:
- 1 Security Group (`aws_security_group.web_ssh`)
- N EC2 instance (`aws_instance.basic_ec2`) dengan `count = var.instance_count`
- Output list instance ID, public IP, security group ID, dan output EIP (saat `enable_eip=true`)

## Resource Ringkas

- Region default: `us-east-1`
- AMI default: `ami-091138d0f0d41ff90`
- Instance type default: `t3.micro`
- Security group dipakai bersama semua instance

## Arsitektur

```mermaid
graph TB
    subgraph AWS["AWS us-east-1"]
      subgraph VPC["Default VPC"]
        SG["aws_security_group.web_ssh"]
        EC20["aws_instance.basic_ec2[0]"]
        EC21["aws_instance.basic_ec2[1]"]
        EC22["aws_instance.basic_ec2[2]"]
      end
    end

    INTERNET["0.0.0.0/0"] -->|22/80/443| SG
    SG --> EC20
    SG --> EC21
    SG --> EC22
```

## File Kunci

- `main.tf` -> resource AWS
- `variables.tf` -> schema variabel
- `envs/<env>.tfvars` -> nilai per environment
- `outputs.tf` -> output akhir
