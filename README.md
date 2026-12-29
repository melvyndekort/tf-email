# tf-email
Family email platform: SES receiving/sending, S3, SNS/SQS, delivery Lambda for mdekort.nl.

Inbound: SES → S3 + SNS → SQS → EventBridge Pipes → Step Functions → Lambda → mail server.
Outbound: the mail server relays through SES.

See `CLAUDE.md` for status and operations, and `Tech/Homelab/planning/family-email-architecture.md`
(Obsidian vault) for the full design.

Layout: `terraform/` (infrastructure), `lambdas/<name>/` (one uv project per Lambda, deployed by its own workflow).
