# tf-email

> For global standards, way-of-workings, and pre-commit checklist, see `~/.claude/CLAUDE.md`

## Role

AWS/Terraform engineer.

## What This Does

Family email platform for `mdekort.nl` — SES receiving/sending, S3, SNS/SQS and a delivery
Lambda, replacing Cloudflare Email Routing + Gmail "Send mail as" (removed by Google, Jan 2027).
Full design: `Tech/Homelab/planning/family-email-architecture.md` in the Obsidian vault.

## Current status

Bootstrap only: SES domain identity + DKIM for `test.mdekort.nl`, so the AWS Support case for
SES production access has a verified identity to point at. The production `mdekort.nl` identity,
receipt rule set, S3/SNS/SQS and delivery Lambda come in later PRs, proven against the test
subdomain first (architecture doc §12).

## Repository Structure

- `terraform/` — SES, S3, SNS/SQS, delivery Lambda, IAM (grows over the migration)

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
- `tf-cloudflare` — DNS records for domain verification/DKIM (`terraform/dns_mdekort_nl.tf`)
- `email-infra` — the current Cloudflare Email Routing setup for `mdekort.nl`/`melvyn.dev`/
  `dekort.dev`; `mdekort.nl`'s entries there get removed at cutover (architecture doc §12 step 8)
