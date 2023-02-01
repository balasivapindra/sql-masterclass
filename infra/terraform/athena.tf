# ==============================================
# AWS Athena for serverless SQL practice
# ==============================================

# S3 bucket for Athena query results
resource "aws_s3_bucket" "athena_results" {
  bucket = "sql-masterclass-athena-results-${var.environment}"

  tags = {
    Name = "sql-masterclass-athena-results"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "athena_results" {
  bucket = aws_s3_bucket.athena_results.id

  rule {
    id     = "expire-old-results"
    status = "Enabled"

    expiration {
      days = 30
    }

    filter {
      prefix = "query-results/"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "athena_results" {
  bucket = aws_s3_bucket.athena_results.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "athena_results" {
  bucket = aws_s3_bucket.athena_results.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# S3 bucket for source data (CSV/Parquet files for Athena tables)
resource "aws_s3_bucket" "data" {
  bucket = "sql-masterclass-data-${var.environment}"

  tags = {
    Name = "sql-masterclass-data"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "data" {
  bucket = aws_s3_bucket.data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket = aws_s3_bucket.data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Athena workgroup
resource "aws_athena_workgroup" "masterclass" {
  name = "sql-masterclass-${var.environment}"

  configuration {
    enforce_workgroup_configuration = true
    publish_cloudwatch_metrics_enabled = true

    result_configuration {
      output_location = "s3://${aws_s3_bucket.athena_results.id}/query-results/"

      encryption_configuration {
        encryption_option = "SSE_S3"
      }
    }

    engine_version {
      selected_engine_version = "Athena engine version 3"
    }

    # Cost control: limit query scan to 1GB
    bytes_scanned_cutoff_per_query = 1073741824
  }

  tags = {
    Name = "sql-masterclass-workgroup"
  }
}

# Athena database (Glue catalog)
resource "aws_athena_database" "masterclass" {
  name   = "sql_masterclass"
  bucket = aws_s3_bucket.athena_results.id

  encryption_configuration {
    encryption_option = "SSE_S3"
  }
}

# IAM role for Athena access
resource "aws_iam_role" "athena_user" {
  name = "sql-masterclass-athena-user-${var.environment}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "athena.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "athena_user" {
  name = "athena-access"
  role = aws_iam_role.athena_user.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket",
          "s3:PutObject"
        ]
        Resource = [
          aws_s3_bucket.athena_results.arn,
          "${aws_s3_bucket.athena_results.arn}/*",
          aws_s3_bucket.data.arn,
          "${aws_s3_bucket.data.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "athena:StartQueryExecution",
          "athena:GetQueryExecution",
          "athena:GetQueryResults",
          "athena:StopQueryExecution"
        ]
        Resource = [
          aws_athena_workgroup.masterclass.arn
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "glue:GetDatabase",
          "glue:GetTable",
          "glue:GetTables",
          "glue:GetPartitions"
        ]
        Resource = ["*"]
      }
    ]
  })
}
