variable "aws_region" {
  description = "AWS region to deploy resources."
  type        = string
}

variable "aws_profile" {
  description = "AWS CLI profile."
  type        = string
}

variable "availability_zones" {
  description = "List of Availability Zones."
  type        = list(string)
}

variable "vpc_configs" {
  description = "Configuration for VPCs."
  type = map(object({
    cidr_block            = string
    public_subnet_blocks  = list(string)
    private_subnet_blocks = list(string)
  }))
}

variable "custom_ami" {
  description = "Custom AMI ID to launch EC2 instance."
  type        = string
}

variable "mysql_port" {
  description = "MySQL database port, default is 3306."
  type        = number
  default     = 3306
}

# variable "db_password" {
#   description = "RDS master password"
#   type        = string
#   sensitive   = true
# }

variable "profile_hosted_zone_id" {
  description = "Route 53 hosted zone ID for the current profile"
  type        = string
}

variable "profile_domain_name" {
  description = "Domain name for the current profile"
  type        = string
}

variable "root_hosted_zone_id" {
  description = "Route 53 hosted zone ID for the root domain."
  type        = string
}

variable "root_domain_name" {
  description = "Root domain name."
  type        = string
}

# variable "key_name" {
#   description = "AWS_key_name"
#   type        = string
# }