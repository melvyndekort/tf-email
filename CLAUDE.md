# tf-email

> For global standards, way-of-workings, and pre-commit checklist, see `~/.claude/CLAUDE.md`

## Role

AWS/Terraform engineer.

## What This Does

Family email platform for `mdekort.nl` — SES receiving/sending, S3, SNS/SQS and a delivery
Lambda, plus DMARC/TLS-RPT collection, and the Cloudflare Email Routing left over from Gmail.
`mdekort.nl` was cut over from Gmail to this platform on 2027-01-01 (Google had withdrawn the
removal of "Send mail as" on 2026-12-16; Melvyn migrated anyway). The Gmail "Send mail as" SMTP
users (`gmail-send-as.tf`) were removed 2027-01-02 once Melvyn dropped "Send mail as" from Gmail.
Full design: `Tech/Homelab/planning/family-email-architecture.md` in the Obsidian vault.

## Current status

All three domains run fully on the pipeline; `mdekort.nl` uses the module defaults (SES MX,
SES-only SPF) like every other domain. Backup and DMARC report checks done 2027-01-02; Gmail
send-as removed the same day; the Cloudflare Email Routing rollback path (`email-routing.tf`,
`var.mdekort_inbound`, the five forwarding destination addresses) removed the same day too.

**Known leftover:** a zone-level Email Routing catch-all rule for `mdekort.nl` (not
Terraform-managed, `source: "api"`) still exists in Cloudflare, forwarding to
`melvyndekort@gmail.com`. `cloudflare_email_routing_catch_all` destroy only removes the
resource from Terraform state — the provider cannot delete/reset this singleton via the API
(confirmed by the apply's own warning and a direct API check). No live effect (MX no longer
points at Cloudflare); Melvyn plans to disable it by hand later (dashboard or a direct API
call with his own token).

Still open: trim the MTA-STS policy, and SPF `-all` after a couple of weeks of clean DMARC
reports. The runbook is
`Tech/Homelab/planning/family-email-cutover.md` in the Obsidian vault, day-to-day operation is in
`Tech/Homelab/infrastructure/email-operations.md`. `email-infra` was retired and archived on 2026-12-29;
everything it held lives here.

## Mail flow

SES → S3 + SNS → SQS → EventBridge Pipes → Step Functions → Lambda → SMTP with client
certificate → Postfix `:2525` on `compute-1`.

## Repository Structure

- `terraform/` — single root and single state, one file per component:
  `email-domains.tf` (+ `modules/email_domain`) per-domain SES identity, DKIM, rule and DNS;
  `ses.tf` rule set and the sent-archive domain with its DNS; `mta-sts.tf` the shared MTA-STS Pages project (files in `mta-sts/`, published by `mta-sts.yml`); `s3.tf`, `sns-sqs.tf`, `pipes.tf`,
  `step-functions.tf` the inbound pipeline; `mail-delivery.tf` and `dmarc-collection.tf` the two
  Lambdas (placeholder code only) with everything that belongs to them; `postfix-relay.tf` the
  outbound SMTP user; `monitoring.tf` alarms and their routing
- `lambdas/mail_delivery/` — delivery Lambda: fetches one message from S3 and relays it over SMTP
- `lambdas/dmarc_processor/` — DMARC/TLS-RPT report processor, alerts through ntfy
- Each Lambda is its own uv project (`handler.py`, `test_handler.py`, `pyproject.toml`, `uv.lock`,
  `.python-version`), so dependencies, coverage and deploys never mix. `make test` / `make lint`
  loop over `lambdas/*/`.

## Mail domains (`terraform/modules/email_domain`)

`melvyn.dev`, `dekort.dev` and `mdekort.nl` are instances of one module, called with `for_each`
over `local.email_domains` in `email-domains.tf`. Convention over configuration: the module takes
only `domain`, `zone_id`, `cloudflare_account_id` and `dns_groups`; everything every domain shares
(MX host, SPF, MTA-STS project and id, DMARC/TLS-RPT addresses, `bounce.<domain>` as MAIL FROM) is a
local inside the module. Change a convention for all domains at once, not per domain.

- Per domain it manages the SES identity, DKIM and, depending on `dns_groups`, the Cloudflare
  records: `verification`, `dkim`, `mx`, `spf`, `mail_from` (also creates the SES MAIL FROM setting),
  `mta_sts` (also the Pages custom domain), `dmarc`, `dkim_policy`, `bimi`, `tls_rpt`.
- `dns_groups` defaults to all groups. A group that is not listed creates nothing, which is how
  `mdekort.nl` lists `mx` and `spf` too — it used to override them (`mx_records`, `spf` in
  `email-domains.tf`) with Cloudflare Email Routing's MX records and SPF include while `email-routing.tf`
  managed the forwarding rules and catch-all (the rollback path to Gmail). Both were removed
  2027-01-02 once the cutover was confirmed stable, destroying the rules, catch-all and the five
  Cloudflare Email Routing destination addresses; `mdekort.nl` now just takes the module defaults
  (SES MX, SES-only SPF) like every other domain. The dashboard Email Routing toggle is not managed here.
- The inbound receipt rule and the `<domain>._report._dmarc` authorization records are `for_each`
  resources over the same map in `email-domains.tf`. Rule order does not matter (recipients do not
  overlap), so the rules ignore `after`.
- Not in the module: `sent-archive` (`ses.tf`) and `dmarc.mdekort.nl`
  (`dmarc-collection.tf`) have a different shape.
- **Migrating a record group for `mdekort.nl`:** (1) in the source repo, a `removed { lifecycle {
  destroy = false } }` block for those records, applied first; (2) here, add the group to
  `mdekort.nl`'s `dns_groups` and an `import` block per record into
  `module.email_domain["mdekort.nl"].cloudflare_dns_record.this["<key>"]` (id `<zone_id>/<record_id>`;
  keys are the group names, `dkim-0`..`dkim-2`, `mail_from_mx`/`mail_from_spf`,
  `mta_sts_cname`/`mta_sts_txt`); (3) both plans must show no create or destroy. Importing, not
  recreating, avoids Cloudflare's duplicate-MX rejection. Check that the module's value matches the
  live record (e.g. SPF `~all` is the convention; a different `mdekort.nl` value means changing the
  convention for every domain in a reviewed PR).
- Moving resources between addresses needs per-instance `moved` blocks and a `0 add, 0 destroy`
  plan; a plain `git revert` of such a change would destroy and recreate live DNS/SES resources.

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
- Alarms `mail-delivery-errors` and `mail-delivery-dead-letters` notify through ntfy. All alarms
  (also SES bounce/complaint rate and `dmarc-processor-errors`) go through one EventBridge rule, the
  `mail-alarms-eventbridge-role` in this account and the shared `aws-notifications` topic.
  To test the routing without breaking anything, `aws cloudwatch set-alarm-state --alarm-name <alarm>
  --state-value ALARM` on an alarm that is currently OK (verified 2026-12-29); it resets itself.
  `mail-delivery-dead-letters` stays in ALARM while the DLQ is non-empty and sends no new
  notification for further dead letters, so empty the DLQ after handling it.
- To test the DMARC path, mail a fabricated aggregate report (gzipped XML attachment) to
  `dmarc@dmarc.mdekort.nl` through the Postfix container on `compute-1`
  (`sudo docker exec -i mailserver sendmail -i -f <sender> dmarc@dmarc.mdekort.nl`).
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
- `email-infra` — archived 2026-12-29; its records, routing and SMTP users moved here
