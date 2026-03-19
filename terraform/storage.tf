variable "s3_bucket_name" {
  description = "Name for the S3 bucket (must be globally unique)"
  type        = string
}

resource "aws_s3_bucket" "ducklake" {
  bucket = var.s3_bucket_name

  tags = {
    project    = "ducklake"
    managed_by = "terraform"
  }
}

resource "aws_s3_bucket_versioning" "ducklake" {
  bucket = aws_s3_bucket.ducklake.id

  versioning_configuration {
    status = "Disabled"
  }
}

resource "aws_s3_bucket_public_access_block" "ducklake" {
  bucket = aws_s3_bucket.ducklake.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
