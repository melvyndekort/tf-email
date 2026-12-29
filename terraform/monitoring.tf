resource "aws_cloudwatch_metric_alarm" "mail_delivery_errors" {
  alarm_name          = "mail-delivery-errors"
  alarm_description   = "Inbound mail delivery to the home server is failing and being retried"
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  dimensions          = { FunctionName = aws_lambda_function.mail_delivery.function_name }
  statistic           = "Sum"
  period              = 900
  evaluation_periods  = 1
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "mail_delivery_dlq" {
  alarm_name          = "mail-delivery-dead-letters"
  alarm_description   = "Inbound mail is in the dead-letter queue and needs a manual redrive"
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateNumberOfMessagesVisible"
  dimensions          = { QueueName = aws_sqs_queue.mail_delivery_dlq.name }
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "ses_bounce_rate" {
  alarm_name          = "ses-bounce-rate"
  alarm_description   = "SES bounce rate is at the level where AWS puts the account under review (5%); sending pauses at 10%"
  namespace           = "AWS/SES"
  metric_name         = "Reputation.BounceRate"
  statistic           = "Maximum"
  period              = 900
  evaluation_periods  = 1
  threshold           = 0.05
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "ses_complaint_rate" {
  alarm_name          = "ses-complaint-rate"
  alarm_description   = "SES complaint rate is at the level where AWS puts the account under review (0.1%); sending pauses at 0.5%"
  namespace           = "AWS/SES"
  metric_name         = "Reputation.ComplaintRate"
  statistic           = "Maximum"
  period              = 900
  evaluation_periods  = 1
  threshold           = 0.001
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_metric_alarm" "dmarc_processor_errors" {
  alarm_name          = "dmarc-processor-errors"
  alarm_description   = "The DMARC/TLS-RPT report processor Lambda is failing"
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  dimensions          = { FunctionName = aws_lambda_function.dmarc_processor.function_name }
  statistic           = "Sum"
  period              = 900
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
}

resource "aws_cloudwatch_event_rule" "mail_delivery_alarms" {
  name        = "mail-delivery-alarm-notifications"
  description = "Send mail delivery alarms to the shared notifications topic"

  event_pattern = jsonencode({
    source        = ["aws.cloudwatch"]
    "detail-type" = ["CloudWatch Alarm State Change"]
    resources = [
      aws_cloudwatch_metric_alarm.mail_delivery_errors.arn,
      aws_cloudwatch_metric_alarm.mail_delivery_dlq.arn,
      aws_cloudwatch_metric_alarm.ses_bounce_rate.arn,
      aws_cloudwatch_metric_alarm.ses_complaint_rate.arn,
      aws_cloudwatch_metric_alarm.dmarc_processor_errors.arn,
    ]
    detail = { state = { value = ["ALARM"] } }
  })
}

resource "aws_iam_role" "eventbridge_notifications" {
  name = "mail-alarms-eventbridge-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "events.amazonaws.com" }
      }
    ]
  })
}

# The shared topic's policy (tf-aws, management/notifications.tf) lets any
# principal in the organization publish, so a role in this account is enough.
resource "aws_iam_role_policy" "eventbridge_notifications" {
  name = "publish-to-shared-notifications-topic"
  role = aws_iam_role.eventbridge_notifications.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = "arn:aws:sns:eu-west-1:075673041815:aws-notifications"
      }
    ]
  })
}

resource "aws_cloudwatch_event_target" "mail_delivery_alarms" {
  rule     = aws_cloudwatch_event_rule.mail_delivery_alarms.name
  arn      = "arn:aws:sns:eu-west-1:075673041815:aws-notifications"
  role_arn = aws_iam_role.eventbridge_notifications.arn
}
