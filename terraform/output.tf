output "ducklake_postgres_host" {
  description = "Hostname of the RDS PostgreSQL instance"
  value       = aws_db_instance.ducklake.address
}

output "ducklake_postgres_port" {
  description = "Port of the RDS PostgreSQL instance"
  value       = aws_db_instance.ducklake.port
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket for DuckLake data"
  value       = aws_s3_bucket.ducklake.id
}

# RDS exposes the endpoint (host:port) only after apply. The local_file provider
# computes its content at plan time and can't handle unknown values, so we use
# terraform_data + local-exec instead, which runs after all values are resolved.
resource "terraform_data" "outputs" {
  triggers_replace = [
    aws_db_instance.ducklake.address,
    aws_db_instance.ducklake.port,
    var.region,
    var.s3_bucket_name,
  ]

  provisioner "local-exec" {
    environment = {
      OUTPUT_JSON = jsonencode({
        ducklake_postgres_host = aws_db_instance.ducklake.address
        ducklake_postgres_port = aws_db_instance.ducklake.port
        s3_data_path           = "s3://${var.s3_bucket_name}"
        s3_region              = var.region
      })
    }
    command = "mkdir -p '${path.module}/../data' && printf '%s' \"$OUTPUT_JSON\" > '${path.module}/../data/outputs.json'"
  }
}
