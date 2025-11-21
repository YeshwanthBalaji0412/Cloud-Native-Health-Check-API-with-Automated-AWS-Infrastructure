# Create Security Group for RDS Instance
resource "aws_security_group" "db_sg" {
  vpc_id = aws_vpc.tf_aws_vpc["vpc1"].id

  # Allow MySQL from Application Security Group
  ingress {
    from_port       = var.mysql_port
    to_port         = var.mysql_port
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }


  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "tf-aws-db-sg"
  }
}
