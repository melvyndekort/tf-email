resource "aws_sfn_state_machine" "mail_delivery" {
  name     = "mail-delivery"
  role_arn = aws_iam_role.mail_delivery_sfn.arn

  definition = jsonencode({
    QueryLanguage = "JSONata"
    StartAt       = "Process"
    States = {
      Process = {
        Type = "Parallel"
        Branches = [{
          StartAt = "Parse"
          States = {
            Parse = {
              Type   = "Pass"
              Output = "{% $parse($parse($states.input[0].body).Message) %}"
              Assign = {
                message = "{% $parse($parse($states.input[0].body).Message) %}"
              }
              Next = "CheckSetupNotification"
            }
            CheckSetupNotification = {
              Type = "Choice"
              Choices = [{
                Condition = "{% $states.input.mail.messageId = 'AMAZON_SES_SETUP_NOTIFICATION' %}"
                Next      = "MarkDropped"
              }]
              Default = "CheckVirus"
            }
            CheckVirus = {
              Type = "Choice"
              Choices = [{
                Condition = "{% $states.input.receipt.virusVerdict.status = 'FAIL' %}"
                Next      = "MarkDropped"
              }]
              Default = "Deliver"
            }
            MarkDropped = {
              Type     = "Task"
              Resource = "arn:aws:states:::aws-sdk:s3:copyObject"
              Arguments = {
                Bucket     = "{% $message.receipt.action.bucketName %}"
                Key        = "{% 'dropped/' & $substringAfter($message.receipt.action.objectKey, 'inbound/') %}"
                CopySource = "{% $message.receipt.action.bucketName & '/' & $message.receipt.action.objectKey %}"
              }
              Retry = [{
                ErrorEquals     = ["States.ALL"]
                IntervalSeconds = 2
                BackoffRate     = 2
                MaxAttempts     = 3
              }]
              Next = "DeleteDroppedInbound"
            }
            DeleteDroppedInbound = {
              Type     = "Task"
              Resource = "arn:aws:states:::aws-sdk:s3:deleteObject"
              Arguments = {
                Bucket = "{% $message.receipt.action.bucketName %}"
                Key    = "{% $message.receipt.action.objectKey %}"
              }
              Retry = [{
                ErrorEquals     = ["States.ALL"]
                IntervalSeconds = 2
                BackoffRate     = 2
                MaxAttempts     = 3
              }]
              Next = "Dropped"
            }
            Dropped = {
              Type = "Succeed"
            }
            Deliver = {
              Type           = "Task"
              Resource       = "arn:aws:states:::lambda:invoke"
              TimeoutSeconds = 35
              Arguments = {
                FunctionName = aws_lambda_function.mail_delivery.arn
                Payload      = "{% $message %}"
              }
              Retry = [{
                ErrorEquals = [
                  "TransientDeliveryError",
                  "Lambda.ServiceException",
                  "Lambda.AWSLambdaException",
                  "Lambda.SdkClientException",
                  "Lambda.TooManyRequestsException",
                  "States.Timeout",
                ]
                IntervalSeconds = 30
                BackoffRate     = 2
                MaxDelaySeconds = 3600
                MaxAttempts     = 30
              }]
              Next = "MarkProcessed"
            }
            MarkProcessed = {
              Type     = "Task"
              Resource = "arn:aws:states:::aws-sdk:s3:copyObject"
              Arguments = {
                Bucket     = "{% $message.receipt.action.bucketName %}"
                Key        = "{% 'processed/' & $substringAfter($message.receipt.action.objectKey, 'inbound/') %}"
                CopySource = "{% $message.receipt.action.bucketName & '/' & $message.receipt.action.objectKey %}"
              }
              Retry = [{
                ErrorEquals     = ["States.ALL"]
                IntervalSeconds = 2
                BackoffRate     = 2
                MaxAttempts     = 3
              }]
              Next = "DeleteProcessedInbound"
            }
            DeleteProcessedInbound = {
              Type     = "Task"
              Resource = "arn:aws:states:::aws-sdk:s3:deleteObject"
              Arguments = {
                Bucket = "{% $message.receipt.action.bucketName %}"
                Key    = "{% $message.receipt.action.objectKey %}"
              }
              Retry = [{
                ErrorEquals     = ["States.ALL"]
                IntervalSeconds = 2
                BackoffRate     = 2
                MaxAttempts     = 3
              }]
              End = true
            }
          }
        }]
        Catch = [{
          ErrorEquals = ["States.ALL"]
          Output      = "{% $states.input %}"
          Next        = "DeadLetter"
        }]
        End = true
      }
      DeadLetter = {
        Type     = "Task"
        Resource = "arn:aws:states:::sqs:sendMessage"
        Output   = "{% $states.input %}"
        Arguments = {
          QueueUrl    = aws_sqs_queue.mail_delivery_dlq.url
          MessageBody = "{% $states.input[0].body %}"
        }
        Retry = [{
          ErrorEquals     = ["States.ALL"]
          IntervalSeconds = 2
          BackoffRate     = 2
          MaxAttempts     = 3
        }]
        Next = "MarkFailed"
      }
      MarkFailed = {
        Type     = "Task"
        Resource = "arn:aws:states:::aws-sdk:s3:copyObject"
        Output   = "{% $states.input %}"
        Arguments = {
          Bucket     = "{% $parse($parse($states.input[0].body).Message).receipt.action.bucketName %}"
          Key        = "{% 'failed/' & $substringAfter($parse($parse($states.input[0].body).Message).receipt.action.objectKey, 'inbound/') %}"
          CopySource = "{% $parse($parse($states.input[0].body).Message).receipt.action.bucketName & '/' & $parse($parse($states.input[0].body).Message).receipt.action.objectKey %}"
        }
        Retry = [{
          ErrorEquals     = ["States.ALL"]
          IntervalSeconds = 2
          BackoffRate     = 2
          MaxAttempts     = 3
        }]
        Next = "DeleteFailedInbound"
      }
      DeleteFailedInbound = {
        Type     = "Task"
        Resource = "arn:aws:states:::aws-sdk:s3:deleteObject"
        Arguments = {
          Bucket = "{% $parse($parse($states.input[0].body).Message).receipt.action.bucketName %}"
          Key    = "{% $parse($parse($states.input[0].body).Message).receipt.action.objectKey %}"
        }
        Retry = [{
          ErrorEquals     = ["States.ALL"]
          IntervalSeconds = 2
          BackoffRate     = 2
          MaxAttempts     = 3
        }]
        Next = "Failed"
      }
      Failed = {
        Type = "Fail"
      }
    }
  })
}

resource "aws_iam_role" "mail_delivery_sfn" {
  name = "mail-delivery-sfn-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "states.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "mail_delivery_sfn" {
  name = "mail-delivery-sfn"
  role = aws_iam_role.mail_delivery_sfn.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["lambda:InvokeFunction"]
        Resource = aws_lambda_function.mail_delivery.arn
      },
      {
        Effect   = "Allow"
        Action   = ["sqs:SendMessage"]
        Resource = aws_sqs_queue.mail_delivery_dlq.arn
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.mail.arn}/inbound/*"
      },
      {
        Effect = "Allow"
        Action = ["s3:PutObject"]
        Resource = [
          "${aws_s3_bucket.mail.arn}/processed/*",
          "${aws_s3_bucket.mail.arn}/failed/*",
          "${aws_s3_bucket.mail.arn}/dropped/*",
        ]
      },
    ]
  })
}
