data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "mail" {
  bucket = "mdekort-mail-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_versioning" "mail" {
  bucket = aws_s3_bucket.mail.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "mail" {
  bucket                  = aws_s3_bucket.mail.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "mail" {
  bucket = aws_s3_bucket.mail.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "mail" {
  bucket = aws_s3_bucket.mail.id

  rule {
    id     = "expire-noncurrent-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 1
    }
  }

  rule {
    id     = "expire-processed"
    status = "Enabled"

    filter {
      prefix = "processed/"
    }

    expiration {
      days = 90
    }
  }

  rule {
    id     = "expire-dropped"
    status = "Enabled"

    filter {
      prefix = "dropped/"
    }

    expiration {
      days = 30
    }
  }

  rule {
    id     = "expire-failed"
    status = "Enabled"

    filter {
      prefix = "failed/"
    }

    expiration {
      days = 365
    }
  }

  rule {
    id     = "expire-inbound"
    status = "Enabled"

    filter {
      prefix = "inbound/"
    }

    expiration {
      days = 365
    }
  }

  rule {
    id     = "expire-sent-archive"
    status = "Enabled"

    filter {
      prefix = "sent-archive/"
    }

    expiration {
      days = 365
    }
  }

  rule {
    id     = "expire-dmarc"
    status = "Enabled"

    filter {
      prefix = "dmarc/"
    }

    expiration {
      days = 90
    }
  }
}

resource "aws_s3_bucket_policy" "mail" {
  bucket = aws_s3_bucket.mail.id
  policy = data.aws_iam_policy_document.mail_bucket.json
}

data "aws_iam_policy_document" "mail_bucket" {
  statement {
    sid       = "AllowSESPuts"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.mail.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["ses.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}
