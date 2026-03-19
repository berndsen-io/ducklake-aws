# DuckLake on AWS

Deploy a [DuckLake](https://ducklake.select/) data lakehouse on AWS using managed services for around 40$/month.

Uses AWS RDS (managed database) for PostgreSQL and S3, reducing the need for operational overhead.

## Architecture

```mermaid
graph TB
    DuckDB["DuckDB<br/>(query engine)"]

    subgraph aws["AWS eu-central-1"]
        PG["RDS PostgreSQL 16<br/>(metadata catalog)"]
        S3["S3<br/>(data files)"]
    end

    DuckDB -- "reads/writes metadata" --> PG
    DuckDB -- "reads/writes data" --> S3

    style aws fill:#fff5f0,stroke:#ff9900,color:#1a1a1a
    style DuckDB fill:#fff200,stroke:#333,color:#1a1a1a
    style PG fill:#336791,stroke:#333,color:#fff
    style S3 fill:#3f8624,stroke:#333,color:#fff
```

## Prerequisites

- [OpenTofu](https://opentofu.org/) >= 1.4.0
- [DuckDB](https://duckdb.org/) v1.4.0+
- An [AWS account](https://aws.amazon.com/) with an IAM user or role that has permissions for RDS, S3, EC2 (security groups/VPC reads)

## Setup

### 1. Configure environment variables

Export your AWS credentials and configuration:

```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export TF_VAR_postgres_db_password="YourStr0ng!Pass"
export TF_VAR_s3_bucket_name="ducklake-changeme"
# export TF_VAR_region="eu-central-1"  # default
```

### 2. Initialize OpenTofu

```bash
cd terraform
tofu init
```

### 3. Apply

```bash
tofu plan
tofu apply
```

### 4. Connect DuckDB to DuckLake

```bash
duckdb -init ../init.sql
```

> `data/outputs.json` is written automatically by OpenTofu during `apply`.

### 5. Query data

```sql
CREATE TABLE flights AS
    SELECT * FROM 'https://duckdb.org/data/flights.csv';

SELECT * FROM flights LIMIT 10;
```

## Environment variables

| Variable | Description |
|---|---|
| `AWS_ACCESS_KEY_ID` | AWS IAM access key (read natively by the provider and DuckDB) |
| `AWS_SECRET_ACCESS_KEY` | AWS IAM secret key (read natively by the provider and DuckDB) |
| `TF_VAR_postgres_db_password` | Password for the `ducklake` DB user |
| `TF_VAR_s3_bucket_name` | S3 bucket name (globally unique) |
| `TF_VAR_region` | AWS region (default: `eu-central-1`) |

## Cost

The smallest RDS instance (`db.t4g.micro`, 2 vCPU, 1 GB RAM) costs ~$11.52/month on-demand. S3 storage costs ~$0.023/GB/month. Free-tier eligible accounts get 750 hours/month of `db.t4g.micro` for 12 months.

If you're using the smallest RDS instance 24/7, and occupy 1 TB of S3 storage, it's around 40$/month.

- [RDS PostgreSQL pricing](https://aws.amazon.com/rds/postgresql/pricing/)
- [RDS Cost Calculator](https://calculator.aws/#/createCalculator/RDSPostgreSQL)
- [S3 pricing](https://aws.amazon.com/s3/pricing/)
- [S3 cost calculator](https://calculator.aws/#/createCalculator/S3)

## Restricting database access

The `aws_vpc_security_group_ingress_rule` in [terraform/rds.tf](terraform/rds.tf) controls which IPs can reach the RDS public endpoint. By default this repo allows `0.0.0.0/0` (all IPs) for convenience. For production use, restrict this to your actual IP:

```hcl
resource "aws_vpc_security_group_ingress_rule" "postgres" {
  security_group_id = aws_security_group.ducklake_postgres.id
  description       = "My workstation"
  cidr_ipv4         = "203.0.113.42/32"
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
}
```

## Destroying the infrastructure

```bash
tofu destroy
```

> The S3 bucket will fail to destroy if it contains objects. Empty the bucket first, or add `force_destroy = true` to `aws_s3_bucket` before running destroy.
