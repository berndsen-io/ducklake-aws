variable "postgres_db_password" {
  description = "Password for the ducklake PostgreSQL user"
  type        = string
  sensitive   = true
}

# Networking — use the account's default VPC and its public subnets.
# The default VPC already has an internet gateway and public route tables,
# so publicly_accessible = true on RDS works without extra networking.

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

resource "aws_db_subnet_group" "ducklake" {
  name       = "ducklake"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    project    = "ducklake"
    managed_by = "terraform"
  }
}

resource "aws_security_group" "ducklake_postgres" {
  name        = "ducklake-postgres"
  description = "Allow PostgreSQL inbound traffic"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    project    = "ducklake"
    managed_by = "terraform"
  }
}

resource "aws_vpc_security_group_ingress_rule" "postgres" {
  security_group_id = aws_security_group.ducklake_postgres.id
  description       = "Allow PostgreSQL from all (see README to restrict)"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.ducklake_postgres.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_db_instance" "ducklake" {
  identifier     = "ducklake"
  engine         = "postgres"
  engine_version = "16"
  instance_class = "db.t4g.micro"

  allocated_storage = 20
  storage_type      = "gp3"

  db_name  = "ducklake_catalog"
  username = "ducklake"
  password = var.postgres_db_password

  db_subnet_group_name   = aws_db_subnet_group.ducklake.name
  vpc_security_group_ids = [aws_security_group.ducklake_postgres.id]
  publicly_accessible    = true

  backup_retention_period = 0
  skip_final_snapshot     = true

  tags = {
    project    = "ducklake"
    managed_by = "terraform"
  }
}
