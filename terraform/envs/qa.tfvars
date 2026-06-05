environment    = "qa"
instance_type  = "t3.micro"
instance_count = 2
enable_eip     = false

extra_ingress_rules = [
  {
    description = "Grafana UI"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
  },
  {
    description = "Prometheus UI"
    from_port   = 9090
    to_port     = 9090
    protocol    = "tcp"
  }
]
