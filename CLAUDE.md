# tf-email

> For global standards, way-of-workings, and pre-commit checklist, see `~/.claude/CLAUDE.md`

## Role

AWS/Terraform engineer.

## What This Does

Family email platform for `mdekort.nl` — SES receiving/sending, S3, SNS/SQS and a delivery
Lambda, replacing Cloudflare Email Routing + Gmail "Send mail as" (removed by Google, Jan 2027).
Full design: `Tech/Homelab/planning/family-email-architecture.md` in the Obsidian vault.

## Current status

Inbound and outbound are built and proven on `test.mdekort.nl`; the production `mdekort.nl`
identity and receipt rule are live. The MX still points to Cloudflare Email Routing until cutover.
Plan and next steps: `Tech/Homelab/planning/family-email-cutover.md` in the Obsidian vault
(phase two moves everything from `email-infra`, including DNS, into this repo).

## Mail flow

SES → S3 + SNS → SQS → EventBridge Pipes → Step Functions → Lambda → SMTP with client
certificate → Postfix `:2525` on `compute-1`.

## Repository Structure

- `terraform/` — single root and single state, one file per component:
  `email-domains.tf` (+ `modules/email_domain`) per-domain SES identity, DKIM, rule and DNS;
  `ses.tf` rule set and the test/sent-archive domains; `s3.tf`, `sns-sqs.tf`, `pipes.tf`,
  `step-functions.tf` the inbound pipeline; `mail-delivery.tf` and `dmarc-collection.tf` the two
  Lambdas (placeholder code only) with everything that belongs to them; `postfix-relay.tf` the
  outbound SMTP user; `monitoring.tf` alarms and their routing
- `lambdas/mail_delivery/` — delivery Lambda: fetches one message from S3 and relays it over SMTP
- `lambdas/dmarc_processor/` — DMARC/TLS-RPT report processor, alerts through ntfy
- Each Lambda is its own uv project (`handler.py`, `test_handler.py`, `pyproject.toml`, `uv.lock`,
  `.python-version`), so dependencies, coverage and deploys never mix. `make test` / `make lint`
  loop over `lambdas/*/`.

## CI/CD

- Terraform creates each Lambda once with placeholder code and `ignore_changes` on
  `filename`/`source_code_hash`; it never deploys real code.
- `terraform-pr.yml` / `terraform-apply.yml` (path filter `terraform/**`) use the shared `gha-workflows`.
- Per Lambda, thin callers (`mail-delivery[-pr].yml`, `dmarc-processor[-pr].yml`, path filter
  `lambdas/<name>/**`) call the reusable `lambda-pr.yml` (ruff, pylint, pytest, Codecov under a
  per-Lambda flag) and `lambda-apply.yml` (package, `aws lambda update-function-code`).
- The Lambda's `.python-version` must match the runtime in Terraform; compiled wheels are ABI-specific.
- Dependabot auto-merges use `GITHUB_TOKEN`, which fires no `push` event, so `dependabot.yml`'s
  `trigger-deploy` job dispatches the matching deploy workflow(s) based on the merged PR's changed paths.

## Operations

- `delivery_paused = true` stops the pipe; inbound mail waits in SQS (14 days).
- Delivery failures are classified by the Lambda: `PermanentDeliveryError` (5xx) skips retries and dead-letters within seconds; `TransientDeliveryError` (4xx/connection) retries with backoff for about 24 hours before dead-lettering.
- S3 object lifecycle by outcome: `inbound/` (still in flight, 365d) → `processed/` (delivered, 90d) on success, `dropped/` (30d) for setup-notification/virus drops, or `failed/` (365d) once dead-lettered. All the move/delete tasks and the dead-letter SQS send retry a few times against transient S3/SQS errors, so a brief blip can't wrongly dead-letter an already-delivered message.
- Redrive from `mail-delivery-dlq` to `mail-delivery` as custom destination; the matching S3 object is under `failed/` by then, not `inbound/`.
- Alarms `mail-delivery-errors` and `mail-delivery-dead-letters` notify through ntfy.
- Creating a receipt rule makes SES send a setup notification to `recipient@example.com`
  (`mail.messageId = "AMAZON_SES_SETUP_NOTIFICATION"`). The state machine's
  `CheckSetupNotification` state detects it right after `Parse` and routes it to the shared
  `MarkDropped`/`Dropped` path (object moves to `dropped/`) without ever invoking the delivery
  Lambda or Postfix.
- **Local testing before pushing a state-machine/pipeline change:** run a real [AWS
  Emulator](https://github.com/aws/aws-emulator) instance and apply this repo's actual,
  unmodified `s3.tf`/`sns-sqs.tf`/`pipes.tf`/`step-functions.tf`/`mail-delivery.tf`/`postfix-relay.tf`
  against it (local backend, provider `endpoints` block pointed at the emulator's port, skip
  `ses.tf`/`email-domains.tf`/`dmarc-collection.tf`/`monitoring.tf`/`outputs.tf` and override `secrets.tf` with a
  dummy `local.secrets`) — this is a real `terraform apply`, not just `validate`, so it exercises
  the actual ASL. Deploy a small stub Lambda that reuses the real `PermanentDeliveryError`/
  `TransientDeliveryError` class names, then drive scenarios with real `aws stepfunctions
  start-execution` calls (success, setup-notification, virus, permanent failure, transient
  failure, malformed body). This caught two real JSONata bugs (`Output` evaluated before
  `Assign` in the same state; `Assign`-scoped variables invisible outside their `Parallel`
  branch) before either ever reached production.

## Terraform Details

- Account: `103975473091` (dedicated `email` subaccount, see `tf-aws`'s `management/account-email.tf`)
- Backend: S3 key `tf-email.tfstate` in `mdekort-tfstate-103975473091`
- Providers: AWS `~> 6.0`
- CI's OIDC role (`github-actions-tf-email`) lives directly in the target account — no
  cross-account `assume_role` needed in `providers.tf`, unlike `tf-aws`'s `accounts/*/`.

## Related Repositories

- `tf-aws` — created and bootstrapped the `email` subaccount (`management/account-email.tf`,
  `accounts/email/`)
- `tf-github` — registers this repo and its `AWS_ROLE_ARN`/`AWS_PLAN_ROLE_ARN` secrets
  (`terraform/repos/tf-email.yaml`, `terraform/github-oidc-roles.tf`)
- `tf-cloudflare` — DNS records for verification/DKIM (`terraform/dns_mdekort_nl_ses*.tf`)
- `homelab` — mail server (`compute-1/email.yml`)
- `email-infra` — current Cloudflare Email Routing and DMARC reporting; retired in phase two
