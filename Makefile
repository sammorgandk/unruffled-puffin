# Thin wrapper so every engineer and CI run Terraform the same way.
#
#   make plan  CLIENT=client-b ENV=staging
#   make apply CLIENT=client-b ENV=staging
#
# Each live/<client>/<env> directory is an independent root module with its
# own backend. client.tfvars carries client-wide values; terraform.tfvars in
# the env directory is auto-loaded by Terraform.

CLIENT ?=
ENV    ?=
DIR     = live/$(CLIENT)/$(ENV)
TF      = terraform -chdir=$(DIR)
VARS    = -var-file=../client.tfvars

.PHONY: check init validate plan apply fmt fmt-check policy

check:
	@test -n "$(CLIENT)" -a -n "$(ENV)" || (echo "usage: make <target> CLIENT=<client> ENV=<env>" && exit 1)
	@test -d "$(DIR)" || (echo "no such root: $(DIR)" && exit 1)

init: check
	$(TF) init -input=false

validate: check init
	$(TF) validate

plan: check init
	$(TF) plan $(VARS) -input=false -out=tfplan

apply: check
	@test -f $(DIR)/tfplan || (echo "run make plan first" && exit 1)
	$(TF) apply -input=false tfplan

fmt:
	terraform fmt -recursive

fmt-check:
	terraform fmt -recursive -check -diff

# Reject unpinned module sources anywhere under live/.
policy:
	@./scripts/check-module-pins.sh
