ANSIBLE_DIR := ansible
TERRAFORM_DIR := terraform
AWS_PROFILE ?= personal

.PHONY: ansible-dev-ping ansible-dev-syntax ansible-dev-bootstrap ansible-dev-monitoring ansible-dev-portainer ansible-dev-deploy
.PHONY: terraform-fmt terraform-validate
.PHONY: terraform-dev-init terraform-dev-workspace terraform-dev-plan terraform-dev-apply terraform-dev-destroy
.PHONY: terraform-qa-init terraform-qa-workspace terraform-qa-plan terraform-qa-apply terraform-qa-destroy
.PHONY: terraform-prod-init terraform-prod-workspace terraform-prod-plan terraform-prod-apply terraform-prod-destroy

ansible-dev-ping:
	cd $(ANSIBLE_DIR) && ansible dev -m ping

ansible-dev-syntax:
	cd $(ANSIBLE_DIR) && ansible-playbook site.yml --syntax-check
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/deploy-monitoring.yml --syntax-check
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/deploy-portainer-agent.yml --syntax-check

ansible-dev-bootstrap:
	cd $(ANSIBLE_DIR) && ansible-playbook site.yml --limit dev

ansible-dev-monitoring:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/deploy-monitoring.yml --limit dev

ansible-dev-portainer:
	cd $(ANSIBLE_DIR) && ansible-playbook playbooks/deploy-portainer-agent.yml --limit dev

ansible-dev-deploy: ansible-dev-bootstrap ansible-dev-monitoring ansible-dev-portainer

terraform-fmt:
	cd $(TERRAFORM_DIR) && terraform fmt -recursive

terraform-validate:
	cd $(TERRAFORM_DIR) && terraform validate

terraform-dev-init:
	cd $(TERRAFORM_DIR) && terraform init

terraform-dev-workspace:
	cd $(TERRAFORM_DIR) && terraform workspace select dev || terraform workspace new dev

terraform-dev-plan: terraform-dev-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform plan -var-file=envs/dev.tfvars

terraform-dev-apply: terraform-dev-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform apply -var-file=envs/dev.tfvars

terraform-dev-destroy: terraform-dev-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform destroy -var-file=envs/dev.tfvars

terraform-qa-init:
	cd $(TERRAFORM_DIR) && terraform init

terraform-qa-workspace:
	cd $(TERRAFORM_DIR) && terraform workspace select qa || terraform workspace new qa

terraform-qa-plan: terraform-qa-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform plan -var-file=envs/qa.tfvars

terraform-qa-apply: terraform-qa-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform apply -var-file=envs/qa.tfvars

terraform-qa-destroy: terraform-qa-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform destroy -var-file=envs/qa.tfvars

terraform-prod-init:
	cd $(TERRAFORM_DIR) && terraform init

terraform-prod-workspace:
	cd $(TERRAFORM_DIR) && terraform workspace select prod || terraform workspace new prod

terraform-prod-plan: terraform-prod-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform plan -var-file=envs/prod.tfvars

terraform-prod-apply: terraform-prod-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform apply -var-file=envs/prod.tfvars

terraform-prod-destroy: terraform-prod-workspace
	cd $(TERRAFORM_DIR) && AWS_PROFILE=$(AWS_PROFILE) terraform destroy -var-file=envs/prod.tfvars
