terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_vpc" "default" {
  default = true
}

resource "aws_security_group" "web_ssh" {
  name        = "${var.security_group_name}-${var.environment}"
  description = "Allow SSH, HTTP, and HTTPS access"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = local.effective_ssh_cidr_blocks
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = var.http_cidr_blocks
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.https_cidr_blocks
  }

  dynamic "ingress" {
    for_each = local.effective_extra_ingress_rules

    content {
      description = ingress.value.description
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
    }
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.security_group_name}-${var.environment}"
    Environment = var.environment
  }
}

resource "aws_instance" "basic_ec2" {
  count = var.instance_count

  ami                         = var.ami_id
  instance_type               = var.instance_type
  key_name                    = var.key_name
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.web_ssh.id]

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = var.root_volume_type
    encrypted             = var.root_volume_encrypted
    delete_on_termination = var.root_volume_delete_on_termination

    tags = {
      Name        = "${var.instance_name_prefix}-${var.environment}-${count.index + 1}-root"
      Environment = var.environment
    }
  }

  tags = {
    Name        = "${var.instance_name_prefix}-${var.environment}-${count.index + 1}"
    Environment = var.environment
  }
}

resource "aws_eip" "basic_ec2" {
  count  = var.enable_eip ? var.instance_count : 0
  domain = "vpc"

  tags = {
    Name        = "${var.instance_name_prefix}-${var.environment}-eip-${count.index + 1}"
    Environment = var.environment
  }
}

resource "aws_eip_association" "basic_ec2" {
  count = var.enable_eip ? var.instance_count : 0

  instance_id   = aws_instance.basic_ec2[count.index].id
  allocation_id = aws_eip.basic_ec2[count.index].id
}
