resource "aws_pipes_pipe" "mail_delivery" {
  name          = "mail-delivery"
  role_arn      = aws_iam_role.mail_delivery_pipe.arn
  source        = aws_sqs_queue.mail_delivery.arn
  target        = aws_sfn_state_machine.mail_delivery.arn
  desired_state = var.delivery_paused ? "STOPPED" : "RUNNING"

  source_parameters {
    sqs_queue_parameters {
      batch_size = 1
    }
  }

  target_parameters {
    step_function_state_machine_parameters {
      invocation_type = "FIRE_AND_FORGET"
    }
  }

  depends_on = [aws_iam_role_policy.mail_delivery_pipe]
}

resource "aws_iam_role" "mail_delivery_pipe" {
  name = "mail-delivery-pipe-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "pipes.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "mail_delivery_pipe" {
  name = "mail-delivery-pipe"
  role = aws_iam_role.mail_delivery_pipe.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes",
        ]
        Resource = aws_sqs_queue.mail_delivery.arn
      },
      {
        Effect   = "Allow"
        Action   = ["states:StartExecution"]
        Resource = aws_sfn_state_machine.mail_delivery.arn
      },
    ]
  })
}
