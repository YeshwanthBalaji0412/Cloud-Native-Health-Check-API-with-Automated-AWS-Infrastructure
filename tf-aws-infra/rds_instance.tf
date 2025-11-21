# Creating Private Subnets
resource "aws_subnet" "private" {
  for_each = { for entry in flatten([
    for vpc_key, vpc in var.vpc_configs : [
      for idx, subnet_cidr in vpc.private_subnet_blocks : {
        key      = "${vpc_key}-${idx}"
        vpc_key  = vpc_key
        cidr     = subnet_cidr
        az_index = idx
      }
    ]
  ]) : entry.key => entry }

  vpc_id            = aws_vpc.tf_aws_vpc[each.value.vpc_key].id
  cidr_block        = each.value.cidr
  availability_zone = var.availability_zones[each.value.az_index % length(var.availability_zones)]

  tags = {
    Name = "tf-aws-private-subnet-${each.value.vpc_key}-${each.value.az_index + 1}"
  }
}

# Create RDS Subnet Group 
resource "aws_db_subnet_group" "rds_subnet_group" {
  name        = "tf-rds-subnet-group"
  description = "Subnet group for RDS instance"
  subnet_ids  = [for subnet in aws_subnet.private : subnet.id]

  tags = {
    Name = "tf-rds-subnet-group"
  }
}

# Create RDS Instance
resource "aws_db_instance" "rds_instance" {
  identifier             = "csye6225"
  engine                 = "mysql"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  storage_type           = "gp2"
  storage_encrypted      = true
  kms_key_id             = aws_kms_key.rds_key.arn
  multi_az               = false
  username               = "csye6225"
  password               = random_password.rds_password.result
  db_name                = "csye6225"
  publicly_accessible    = false
  skip_final_snapshot    = true
  apply_immediately      = true
  db_subnet_group_name   = aws_db_subnet_group.rds_subnet_group.name
  vpc_security_group_ids = [aws_security_group.db_sg.id]
  parameter_group_name   = aws_db_parameter_group.rds_param_group.name

  # Add explicit dependency to ensure KMS key is fully created
  depends_on = [
    aws_kms_key.rds_key,
    aws_secretsmanager_secret_version.rds_password_version
  ]

  tags = {
    Name = "tf-rds-instance"
  }
}