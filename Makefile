.PHONY := clean decrypt encrypt init validate plan apply

ifndef AWS_SESSION_TOKEN
  $(error Not logged in, please run 'awsume')
endif

clean:
	@rm -rf \
	terraform/.terraform \
	terraform/.terraform.lock.hcl \
	terraform/secrets.yaml

decrypt: clean
	@aws kms decrypt \
		--ciphertext-blob $$(cat terraform/secrets.yaml.encrypted) \
		--output text \
		--query Plaintext \
		--encryption-context target=tf-email | base64 -d > terraform/secrets.yaml

encrypt:
	@aws kms encrypt \
		--key-id alias/generic \
		--plaintext fileb://terraform/secrets.yaml \
		--encryption-context target=tf-email \
		--output text \
		--query CiphertextBlob > terraform/secrets.yaml.encrypted
	@rm -f terraform/secrets.yaml

init:
	@terraform -chdir=terraform init

validate: init
	@terraform -chdir=terraform validate

plan: init decrypt
	@terraform -chdir=terraform plan

apply: validate decrypt
	@terraform -chdir=terraform apply -input=true -refresh=true
