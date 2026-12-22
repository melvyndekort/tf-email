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

- `terraform/` — SES, S3, SNS/SQS, pipe, state machine, Lambda, alarms, IAM, SSM secrets
- `mail_delivery/` — Lambda handler: fetches one message from S3 and relays it over SMTP
- `tests/` — pytest suite (coverage gate 80%)

## Operations

- `delivery_paused = true` stops the pipe; inbound mail waits in SQS (14 days).
- Failed deliveries retry for about 24 hours, then go to `mail-delivery-dlq`. Redrive to the
  `mail-delivery` queue as custom destination.
- Alarms `mail-delivery-errors` and `mail-delivery-dead-letters` notify through ntfy.
- Creating a receipt rule makes SES send a setup notification to `recipient@example.com`
  (`mail.messageId = "AMAZON_SES_SETUP_NOTIFICATION"`). The state machine's
  `CheckSetupNotification` state detects it right after `Parse` and routes it to `DropSetupNotification`
  (Succeed) without ever invoking the delivery Lambda or Postfix.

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
