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

resource "aws_cloudwatch_event_rule" "mail_delivery_alarms" {
  name        = "mail-delivery-alarm-notifications"
  description = "Send mail delivery alarms to the shared notifications topic"

  event_pattern = jsonencode({
    source        = ["aws.cloudwatch"]
    "detail-type" = ["CloudWatch Alarm State Change"]
    resources = [
      aws_cloudwatch_metric_alarm.mail_delivery_errors.arn,
      aws_cloudwatch_metric_alarm.mail_delivery_dlq.arn,
    ]
    detail = { state = { value = ["ALARM"] } }
  })
}

data "aws_iam_role" "eventbridge_notifications" {
  name = "eventbridge-oidc-notifications-role"
}

resource "aws_cloudwatch_event_target" "mail_delivery_alarms" {
  rule     = aws_cloudwatch_event_rule.mail_delivery_alarms.name
  arn      = "arn:aws:sns:eu-west-1:075673041815:aws-notifications"
  role_arn = data.aws_iam_role.eventbridge_notifications.arn
}
