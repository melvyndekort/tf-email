data "archive_file" "placeholder_lambda" {
  type        = "zip"
  output_path = "lambda.zip"

  source {
    filename = "handler.py"
    content  = <<EOF
def lambda_handler(event, context):
  raise NotImplementedError
EOF
  }
}

resource "aws_iam_role" "mail_delivery" {
  name = "mail-delivery-lambda-role"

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

resource "aws_iam_role_policy_attachment" "mail_delivery_basic" {
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
  role       = aws_iam_role.mail_delivery.name
}

resource "aws_iam_role_policy" "mail_delivery" {
  name = "mail-delivery-lambda"
  role = aws_iam_role.mail_delivery.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ConsumeQueue"
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:ChangeMessageVisibility",
          "sqs:GetQueueAttributes",
        ]
        Resource = aws_sqs_queue.mail_delivery.arn
      },
      {
        Sid      = "ReadInboundMail"
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${aws_s3_bucket.mail.arn}/inbound/*"
      },
      {
        Sid    = "ReadClientCert"
        Effect = "Allow"
        Action = ["ssm:GetParameter"]
        Resource = [
          aws_ssm_parameter.delivery_client_cert.arn,
          aws_ssm_parameter.delivery_client_key.arn,
        ]
      },
    ]
  })
}

resource "aws_lambda_function" "mail_delivery" {
  function_name = "mail-delivery"
  role          = aws_iam_role.mail_delivery.arn
  handler       = "handler.lambda_handler"
  runtime       = "python3.13"
  timeout       = 30
  memory_size   = 256

  # Use inline code for initial deployment - will be updated by pipeline
  filename         = data.archive_file.placeholder_lambda.output_path
  source_code_hash = data.archive_file.placeholder_lambda.output_base64sha256

  environment {
    variables = {
      RELAY_HOST = "smtp.mdekort.nl"
      RELAY_PORT = "2525"
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.mail_delivery_basic,
    aws_iam_role_policy.mail_delivery,
  ]

  lifecycle {
    ignore_changes = [
      filename,
      source_code_hash,
    ]
  }
}

resource "aws_lambda_event_source_mapping" "mail_delivery" {
  event_source_arn = aws_sqs_queue.mail_delivery.arn
  function_name    = aws_lambda_function.mail_delivery.arn
  batch_size       = 1

  function_response_types = ["ReportBatchItemFailures"]
}
