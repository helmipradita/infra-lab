ANSIBLE_DIR := ansible

.PHONY: ansible-dev-ping ansible-dev-syntax ansible-dev-bootstrap ansible-dev-monitoring ansible-dev-portainer ansible-dev-deploy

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
