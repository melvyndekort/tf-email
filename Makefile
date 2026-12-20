.PHONY := clean init validate plan apply

ifndef AWS_SESSION_TOKEN
  $(error Not logged in, please run 'awsume')
endif

clean:
	@rm -rf \
	terraform/.terraform \
	terraform/.terraform.lock.hcl

init:
	@terraform -chdir=terraform init

validate: init
	@terraform -chdir=terraform validate

plan: init
	@terraform -chdir=terraform plan

apply: validate
	@terraform -chdir=terraform apply -input=true -refresh=true
