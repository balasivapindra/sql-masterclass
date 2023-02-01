# ==============================================
# RDS PostgreSQL Instance
# ==============================================

resource "aws_db_instance" "masterclass" {
  identifier     = "sql-masterclass-${var.environment}"
  engine         = "postgres"
  engine_version = "15.4"
  instance_class = "db.t3.micro"

  allocated_storage     = 20
  max_allocated_storage = 50
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = "masterclass"
  username = var.db_username
  password = var.db_password
  port     = 5432

  vpc_security_group_ids = [aws_security_group.rds.id]
  db_subnet_group_name   = aws_db_subnet_group.main.name

  # Backup configuration
  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "Mon:04:00-Mon:05:00"

  # Performance Insights (free tier for db.t3.micro)
  performance_insights_enabled = true

  # Parameter group for tuning
  parameter_group_name = aws_db_parameter_group.masterclass.name

  # Development settings
  skip_final_snapshot       = var.environment == "dev"
  final_snapshot_identifier = var.environment != "dev" ? "sql-masterclass-final-${formatdate("YYYY-MM-DD", timestamp())}" : null
  deletion_protection       = var.environment == "prod"

  # Multi-AZ for production only
  multi_az = var.environment == "prod"

  tags = {
    Name = "sql-masterclass-db"
  }
}

resource "aws_db_parameter_group" "masterclass" {
  name_prefix = "sql-masterclass-"
  family      = "postgres15"
  description = "Custom parameters for SQL Masterclass"

  # Enable query logging for learning purposes
  parameter {
    name  = "log_statement"
    value = "all"
  }

  parameter {
    name  = "log_min_duration_statement"
    value = "100" # Log queries taking > 100ms
  }

  # Enable auto_explain for EXPLAIN output in logs
  parameter {
    name  = "shared_preload_libraries"
    value = "auto_explain"
  }

  parameter {
    name  = "auto_explain.log_min_duration"
    value = "500" # Auto-explain queries > 500ms
  }

  # Performance settings
  parameter {
    name  = "work_mem"
    value = "16384" # 16MB (default is 4MB)
  }

  parameter {
    name  = "effective_cache_size"
    value = "524288" # 512MB
  }

  tags = {
    Name = "sql-masterclass-params"
  }
}
