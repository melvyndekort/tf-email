data "archive_file" "dmarc_processor_placeholder" {
  type        = "zip"
  output_path = "dmarc-processor.zip"

  source {
    filename = "handler.py"
    content  = <<EOF
def handler(event, context):
  raise NotImplementedError("Deployed via CI/CD pipeline")
EOF
  }
}

resource "aws_iam_role" "dmarc_processor" {
  name = "dmarc-processor-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "dmarc_processor_basic" {
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
  role       = aws_iam_role.dmarc_processor.name
}

resource "aws_iam_role_policy" "dmarc_processor" {
  name = "dmarc-processor"
  role = aws_iam_role.dmarc_processor.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadDmarcReports"
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${aws_s3_bucket.mail.arn}/dmarc/*"
      },
      {
        Sid      = "ReadNtfyToken"
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = aws_ssm_parameter.ntfy_token.arn
      },
    ]
  })
}

resource "aws_lambda_function" "dmarc_processor" {
  function_name = "dmarc-processor"
  role          = aws_iam_role.dmarc_processor.arn
  handler       = "handler.handler"
  runtime       = "python3.13"
  timeout       = 60
  memory_size   = 512

  filename         = data.archive_file.dmarc_processor_placeholder.output_path
  source_code_hash = data.archive_file.dmarc_processor_placeholder.output_base64sha256

  environment {
    variables = {
      NTFY_URL = "https://ntfy.mdekort.nl/aws"
    }
  }

  lifecycle {
    ignore_changes = [
      filename,
      source_code_hash,
    ]
  }

  depends_on = [aws_iam_role_policy.dmarc_processor]
}

resource "aws_cloudwatch_log_group" "dmarc_processor" {
  name              = "/aws/lambda/${aws_lambda_function.dmarc_processor.function_name}"
  retention_in_days = 14
}

resource "aws_s3_bucket_notification" "mail" {
  bucket = aws_s3_bucket.mail.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.dmarc_processor.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "dmarc/"
  }

  depends_on = [aws_lambda_permission.dmarc_processor]
}

resource "aws_lambda_permission" "dmarc_processor" {
  statement_id  = "AllowExecutionFromS3Bucket"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dmarc_processor.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.mail.arn
}

resource "aws_ssm_parameter" "ntfy_token" {
  name  = "/email/dmarc/ntfy-token"
  type  = "SecureString"
  value = local.secrets.ntfy.token
}

resource "aws_ses_domain_identity" "dmarc" {
  domain = var.dmarc_subdomain
}

resource "cloudflare_dns_record" "dmarc_ses_verification" {
  zone_id = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name    = "_amazonses.dmarc"
  type    = "TXT"
  ttl     = 300
  content = "\"${aws_ses_domain_identity.dmarc.verification_token}\""

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "cloudflare_dns_record" "dmarc_mx" {
  zone_id  = data.terraform_remote_state.tf_cloudflare.outputs.mdekort_zone_id
  name     = "dmarc"
  type     = "MX"
  ttl      = 300
  priority = 10
  content  = "inbound-smtp.eu-west-1.amazonaws.com"

  lifecycle {
    ignore_changes = [comment_modified_on, created_on, modified_on, proxiable, tags_modified_on]
  }
}

resource "aws_ses_receipt_rule" "dmarc_reports" {
  name          = "dmarc-reports"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = aws_ses_receipt_rule.inbound["dekort.dev"].name
  recipients    = ["dmarc@${var.dmarc_subdomain}"]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "dmarc/"
    position          = 1
  }
}

resource "aws_ses_receipt_rule" "tlsrpt_reports" {
  name          = "tlsrpt-reports"
  rule_set_name = aws_ses_receipt_rule_set.main.rule_set_name
  after         = aws_ses_receipt_rule.dmarc_reports.name
  recipients    = ["tlsrpt@${var.dmarc_subdomain}"]
  enabled       = true
  scan_enabled  = true

  s3_action {
    bucket_name       = aws_s3_bucket.mail.id
    object_key_prefix = "dmarc/"
    position          = 1
  }
}
