# Launch Template
resource "aws_launch_template" "webapp_template" {
  name_prefix   = "csye6225-"
  image_id      = var.custom_ami
  instance_type = "t2.micro"

  # User Data
  user_data = base64encode(<<-EOF
              #!/bin/bash
              exec > /var/log/user-data.log 2>&1  # Capture logs
              set -x  # Enable debugging

              echo "Starting user-data script at $(date)..."

              # Install AWS CLI if not already installed
              if ! command -v aws &> /dev/null; then
                echo "Installing AWS CLI..."
                sudo apt-get update
                sudo apt-get install -y unzip curl
                curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
                unzip awscliv2.zip
                sudo ./aws/install
                rm -rf aws awscliv2.zip
              fi

              # Now continue with your original user data script
              echo "Retrieving RDS password from Secrets Manager..."
              DB_PASSWORD=$(aws secretsmanager get-secret-value \
              --secret-id rds-password \
              --region ${var.aws_region} \
              --query SecretString \
              --output text)
              if [ $? -ne 0 ]; then
                echo "Failed to retrieve RDS password from Secrets Manager"
                exit 1
              fi

              echo "Configuring database and S3 credentials in .env..."
              sudo mkdir -p /opt/csye6225/webapp
              cat << EOT | sudo tee /opt/csye6225/webapp/.env
              DB_HOST=${aws_db_instance.rds_instance.address}
              DB_PORT=3306
              DB_NAME=csye6225
              DB_USER=csye6225
              DB_PASSWORD=$DB_PASSWORD
              S3_BUCKET_NAME=${aws_s3_bucket.web_app_bucket.bucket}
              AWS_REGION=${var.aws_region}
              EOT

              echo "Setting permissions..."
              sudo chown -R csye6225:csye6225 /opt/csye6225
              sudo chmod -R 750 /opt/csye6225
              sudo chmod 600 /opt/csye6225/webapp/.env
              sync  # Ensure file system changes are written

              echo "Creating log files..."
              sudo mkdir -p /var/log
              sudo touch /var/log/csye6225.log /var/log/csye6225_error.log
              sudo chown csye6225:csye6225 /var/log/csye6225.log /var/log/csye6225_error.log

              echo "Configuring CloudWatch Agent..."
              sudo mkdir -p /opt/aws/amazon-cloudwatch-agent/etc
              sudo cat << EOT | sudo tee /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
              {
                "agent": {
                  "metrics_collection_interval": 10,
                  "logfile": "/var/log/amazon-cloudwatch-agent.log",
                  "debug": true
                },
                "logs": {
                  "logs_collected": {
                    "files": {
                      "collect_list": [
                        {
                          "file_path": "/var/log/csye6225.log",
                          "log_group_name": "csye6225-app-logs",
                          "log_stream_name": "{instance_id}",
                          "retention_in_days": 7
                        },
                        {
                          "file_path": "/var/log/csye6225_error.log",
                          "log_group_name": "csye6225-error-logs",
                          "log_stream_name": "{instance_id}",
                          "retention_in_days": 7
                        }
                      ]
                    }
                  }
                },
                "metrics": {
                  "namespace": "CSYE6225/WebApp",
                  "metrics_collected": {
                    "statsd": {
                      "service_address": ":8125",
                      "metrics_collection_interval": 10
                    }
                  }
                }
              }
              EOT

              echo "Stopping any running CloudWatch Agent..."
              sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a stop || true
              echo "Starting CloudWatch Agent..."
              sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json -s || echo "CloudWatch Agent start failed, continuing..."
              echo "Reloading systemd..."
              sudo systemctl daemon-reload
              echo "Resetting any failed service state..."
              sudo systemctl reset-failed csye6225.service || true
              echo "Starting webapp service..."
              sudo systemctl restart csye6225.service
              if [ $? -ne 0 ]; then
                echo "Service failed to start. Logging details:"
                journalctl -u csye6225.service >> /var/log/user-data.log
                cat /var/log/csye6225_error.log >> /var/log/user-data.log 2>/dev/null || echo "No error log available"
                exit 1
              fi
              echo "Final service status..."
              sudo systemctl status csye6225.service >> /var/log/user-data.log 2>&1
              echo "Setup completed at $(date)!"
              EOF
  )

  # Network Interfaces
  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.app_sg.id]
    subnet_id                   = aws_subnet.public["vpc1-0"].id
  }

  # IAM Instance Profile
  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

  # Root Block Device with KMS Encryption
  block_device_mappings {
    device_name = "/dev/sda1"
    ebs {
      volume_size           = 25
      volume_type           = "gp2"
      delete_on_termination = true
      encrypted             = true
      kms_key_id            = aws_kms_key.ec2_key.arn
    }
  }

  # Disable API Termination
  disable_api_termination = false

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "tf-aws-web-app"
    }
  }

  # Add explicit dependency
  depends_on = [
    aws_kms_key.ec2_key,
    time_sleep.wait_for_kms
  ]
}

# Auto-Scaling Group
resource "aws_autoscaling_group" "webapp_asg" {
  name                = "csye6225-asg"
  min_size            = 3
  max_size            = 5
  desired_capacity    = 3
  vpc_zone_identifier = [for subnet in aws_subnet.public : subnet.id]
  target_group_arns   = [aws_lb_target_group.webapp_tg.arn]

  launch_template {
    id      = aws_launch_template.webapp_template.id
    version = "$Latest"
  }

  # Cooldown period
  default_cooldown = 60

  # Tags
  tag {
    key                 = "Name"
    value               = "tf-aws-web-app"
    propagate_at_launch = true
  }

  # Add explicit dependency
  depends_on = [aws_launch_template.webapp_template]
}

# Scaling Policies
# Scale Up Policy (CPU > 5%)
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "scale-up"
  autoscaling_group_name = aws_autoscaling_group.webapp_asg.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = 1
  cooldown               = 60
  policy_type            = "SimpleScaling"
}

# Scale Down Policy (CPU < 3%)
resource "aws_autoscaling_policy" "scale_down" {
  name                   = "scale-down"
  autoscaling_group_name = aws_autoscaling_group.webapp_asg.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = -1
  cooldown               = 60
  policy_type            = "SimpleScaling"
}

# CloudWatch Alarms for Scaling
# Scale Up Alarm (CPU > 5%)
resource "aws_cloudwatch_metric_alarm" "scale_up_alarm" {
  alarm_name          = "scale-up-alarm"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 5
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn]
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp_asg.name
  }
}

# Scale Down Alarm (CPU < 3%)
resource "aws_cloudwatch_metric_alarm" "scale_down_alarm" {
  alarm_name          = "scale-down-alarm"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 3
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp_asg.name
  }
}