# Create RDS Parameter Group
resource "aws_db_parameter_group" "rds_param_group" {
  name        = "tf-rds-param-group"
  family      = "mysql8.0"
  description = "Terraform-managed RDS parameter group"

  # Define custom parameters 
  parameter {
    name         = "slow_query_log"
    value        = "1"
    apply_method = "immediate"
  }

  parameter {
    name         = "long_query_time"
    value        = "2"
    apply_method = "immediate"
  }

  tags = {
    Name = "tf-rds-param-group"
  }
}
