output "instance_ids" {
  value = aws_instance.basic_ec2[*].id
}

output "public_ips" {
  value = aws_instance.basic_ec2[*].public_ip
}

output "security_group_id" {
  value = aws_security_group.web_ssh.id
}
