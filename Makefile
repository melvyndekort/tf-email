.PHONY: clean decrypt encrypt init validate plan apply test lint

test:
	@for dir in lambdas/*/; do \
		echo "=== Testing $$dir ===" && \
		(cd $$dir && uv sync -q --all-extras && uv run pytest -q --cov) || exit 1; \
	done

lint:
	@for dir in lambdas/*/; do \
		echo "=== Linting $$dir ===" && \
		(cd $$dir && uv sync -q --all-extras && uv run ruff check . && uv run ruff format --check . && uv run pylint handler.py test_handler.py) || exit 1; \
	done

# Everything below talks to AWS and needs a session; test/lint above do not.
ifneq ($(filter-out test lint,$(or $(MAKECMDGOALS),all)),)
ifndef AWS_SESSION_TOKEN
  $(error Not logged in, please run 'awsume')
endif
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
