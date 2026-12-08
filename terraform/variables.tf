variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "ami_id" {
  type    = string
  default = "ami-091138d0f0d41ff90"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "key_name" {
  type    = string
  default = "your-aws-key-pair"
}

variable "instance_name_prefix" {
  type    = string
  default = "basic-ec2"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "security_group_name" {
  type    = string
  default = "basic-ec2-web-ssh"
}

variable "trusted_cidr_blocks" {
  type    = list(string)
  default = ["203.0.113.0/24"]
}

variable "ssh_cidr_blocks" {
  type    = list(string)
  default = null
}

variable "http_cidr_blocks" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "https_cidr_blocks" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "root_volume_size" {
  type    = number
  default = 16
}

variable "root_volume_type" {
  type    = string
  default = "gp3"
}

variable "root_volume_encrypted" {
  type    = bool
  default = true
}

variable "root_volume_delete_on_termination" {
  type    = bool
  default = true
}

variable "instance_count" {
  type    = number
  default = 3
}

variable "enable_eip" {
  type    = bool
  default = false
}

variable "extra_ingress_rules" {
  type = list(object({
    description = string
    from_port   = number
    to_port     = number
    protocol    = string
    cidr_blocks = optional(list(string))
  }))
  default = []
}
