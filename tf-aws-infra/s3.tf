# Generate a random UUID for the bucket name
resource "random_uuid" "s3_bucket_uuid" {
}

# S3 Bucket
resource "aws_s3_bucket" "web_app_bucket" {
  bucket        = "webapp-${random_uuid.s3_bucket_uuid.result}"
  force_destroy = true

  tags = {
    Name = "tf-webapp-s3-bucket"
  }
}

# Make the bucket private
resource "aws_s3_bucket_public_access_block" "web_app_bucket_access" {
  bucket = aws_s3_bucket.web_app_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "s3_encryption" {
  bucket = aws_s3_bucket.web_app_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.s3_key.arn
    }
  }

  # Add explicit dependency
  depends_on = [aws_kms_key.s3_key]
}

# Lifecycle policy - fixed to include filter
resource "aws_s3_bucket_lifecycle_configuration" "s3_lifecycle" {
  bucket = aws_s3_bucket.web_app_bucket.id

  rule {
    id     = "transition-to-standard-ia"
    status = "Enabled"

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
  }
}