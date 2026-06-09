environment                       = "prod"
instance_type                     = "t3.micro"
instance_count                    = 3
enable_eip                        = true
root_volume_size                  = 32
root_volume_encrypted             = true
root_volume_delete_on_termination = true

extra_ingress_rules = []
