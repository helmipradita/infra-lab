environment         = "dev"
instance_type       = "c7i-flex.large"
instance_count      = 1
enable_eip          = true
trusted_cidr_blocks = ["203.0.113.10/32", "203.0.113.20/32", "203.0.113.30/32"]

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
  },
  {
    description = "Portainer Agent lab access"
    from_port   = 9001
    to_port     = 9001
    protocol    = "tcp"
  }
]
