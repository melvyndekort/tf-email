resource "aws_sns_topic" "mail_delivery" {
  name              = "mail-delivery"
  kms_master_key_id = "alias/aws/sns"
}

resource "aws_sns_topic_policy" "mail_delivery" {
  arn    = aws_sns_topic.mail_delivery.arn
  policy = data.aws_iam_policy_document.mail_delivery_topic.json
}

data "aws_iam_policy_document" "mail_delivery_topic" {
  statement {
    sid       = "AllowSESPublish"
    effect    = "Allow"
    actions   = ["SNS:Publish"]
    resources = [aws_sns_topic.mail_delivery.arn]

    principals {
      type        = "Service"
      identifiers = ["ses.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = ["arn:aws:ses:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:receipt-rule-set/${aws_ses_receipt_rule_set.main.rule_set_name}:receipt-rule/${aws_ses_receipt_rule.family_test.name}"]
    }
  }
}

resource "aws_sqs_queue" "mail_delivery_dlq" {
  name                      = "mail-delivery-dlq"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
}

resource "aws_sqs_queue" "mail_delivery" {
  name                       = "mail-delivery"
  message_retention_seconds  = 1209600
  visibility_timeout_seconds = 180
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.mail_delivery_dlq.arn
    maxReceiveCount     = 50
  })
}

resource "aws_sqs_queue_redrive_allow_policy" "mail_delivery_dlq" {
  queue_url = aws_sqs_queue.mail_delivery_dlq.id

  redrive_allow_policy = jsonencode({
    redrivePermission = "byQueue"
    sourceQueueArns   = [aws_sqs_queue.mail_delivery.arn]
  })
}

resource "aws_sqs_queue_policy" "mail_delivery" {
  queue_url = aws_sqs_queue.mail_delivery.id
  policy    = data.aws_iam_policy_document.mail_delivery_queue.json
}

data "aws_iam_policy_document" "mail_delivery_queue" {
  statement {
    sid       = "AllowSNSSend"
    effect    = "Allow"
    actions   = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.mail_delivery.arn]

    principals {
      type        = "Service"
      identifiers = ["sns.amazonaws.com"]
    }

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_sns_topic.mail_delivery.arn]
    }
  }
}

resource "aws_sns_topic_subscription" "mail_delivery" {
  topic_arn = aws_sns_topic.mail_delivery.arn
  protocol  = "sqs"
  endpoint  = aws_sqs_queue.mail_delivery.arn
}
