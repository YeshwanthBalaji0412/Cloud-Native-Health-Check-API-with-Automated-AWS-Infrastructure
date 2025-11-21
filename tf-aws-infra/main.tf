# AWS Provider Configuration
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

# Creating VPC
resource "aws_vpc" "tf_aws_vpc" {
  for_each   = var.vpc_configs
  cidr_block = each.value.cidr_block

  tags = {
    Name = "tf-aws-vpc-${each.key}"
  }
}

# Creating Public Subnets
resource "aws_subnet" "public" {
  for_each = { for entry in flatten([
    for vpc_key, vpc in var.vpc_configs : [
      for idx, subnet_cidr in vpc.public_subnet_blocks : {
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
    Name = "tf-aws-public-subnet-${each.value.vpc_key}-${each.value.az_index + 1}"
  }
}

# Creating Internet Gateway
resource "aws_internet_gateway" "ig" {
  for_each = var.vpc_configs
  vpc_id   = aws_vpc.tf_aws_vpc[each.key].id

  tags = {
    Name = "tf-aws-igw-${each.key}"
  }
}

# Creating Public Route Table
resource "aws_route_table" "public_rt" {
  for_each = var.vpc_configs
  vpc_id   = aws_vpc.tf_aws_vpc[each.key].id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.ig[each.key].id
  }

  tags = {
    Name = "tf-aws-public-rt-${each.key}"
  }
}

# Associating Public Subnets with Public Route Table
resource "aws_route_table_association" "public_assoc" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public_rt[split("-", each.key)[0]].id
}

# Application Security Group
resource "aws_security_group" "app_sg" {
  vpc_id = aws_vpc.tf_aws_vpc["vpc1"].id

  # Allow SSH (22) for management
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow application traffic (8080) from the load balancer security group
  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.load_balancer_sg.id]
  }

  # Block MySQL (3306) from external access
  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = []
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "tf-aws-app-sg"
  }
}

# Data source to get the current AWS account ID
data "aws_caller_identity" "current" {}