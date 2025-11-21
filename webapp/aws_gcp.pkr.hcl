# Define Variables
variable "gcp_project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_account_file" {
  description = "GCP Service Account Key File"
  type        = string
}

variable "ssh_username" {
  description = "SSH username for connecting to instances"
  type        = string
  default     = "ubuntu"
}

# AWS AMI Source Configuration
source "amazon-ebs" "ubuntu" {
  ami_name      = "custom-webapp-ubuntu-24-${formatdate("YYYYMMDD-hhmmss", timestamp())}"
  instance_type = "t2.micro"
  region        = "us-east-1"
  source_ami    = "ami-04b4f1a9cf54c11d0"
  ssh_username  = var.ssh_username
  profile       = "githubactionspacker"
  communicator  = "ssh"
  ssh_timeout   = "20m"
}

# Google Compute Engine Image Source
source "googlecompute" "gcp_ubuntu" {
  ssh_username     = var.ssh_username
  project_id       = var.gcp_project_id
  credentials_json = file(var.gcp_account_file)
  source_image     = "ubuntu-2404-noble-amd64-v20250214"
  image_family     = "ubuntu-2404-lts-amd64"
  machine_type     = "e2-medium"
  zone             = "us-east1-b"
  image_name       = "custom-webapp-gcp-{{timestamp}}"
}

# Build Configuration
build {
  sources = [
    "source.amazon-ebs.ubuntu",
    "source.googlecompute.gcp_ubuntu"
  ]

  provisioner "file" {
    source      = "./webapp.zip"
    destination = "/tmp/webapp.zip"
  }

  provisioner "file" {
    source      = "./csye6225.service"
    destination = "/tmp/csye6225.service"
  }

  provisioner "file" {
    source      = "./scripts/create_user.sh"
    destination = "/tmp/create_user.sh"
  }

  provisioner "file" {
    source      = "./scripts/system_setup.sh"
    destination = "/tmp/system_setup.sh"
  }

  provisioner "file" {
    source      = "./scripts/app_setup.sh"
    destination = "/tmp/app_setup.sh"
  }

  provisioner "file" {
    source      = "./scripts/systemd_setup.sh"
    destination = "/tmp/systemd_setup.sh"
  }

  provisioner "shell" {
    inline = [
      "chmod +x /tmp/*.sh || { echo 'chmod failed'; exit 1; }",
      "sudo /tmp/create_user.sh || { echo 'create_user.sh failed'; exit 1; }",
      "sudo /tmp/system_setup.sh || { echo 'system_setup.sh failed'; exit 1; }",
      # Install CloudWatch Agent with enhanced reliability
      "echo 'Installing CloudWatch Agent dependencies...'",
      "sudo apt-get update -y",
      "sudo apt-get install -y libc6", # Ensure base dependencies
      "echo 'Downloading CloudWatch Agent...'",
      "wget https://amazoncloudwatch-agent.s3.amazonaws.com/ubuntu/amd64/latest/amazon-cloudwatch-agent.deb -O /tmp/amazon-cloudwatch-agent.deb || { echo 'Download failed'; exit 1; }",
      "ls -lh /tmp/amazon-cloudwatch-agent.deb", # Verify download
      "echo 'Installing CloudWatch Agent...'",
      "sudo dpkg -i /tmp/amazon-cloudwatch-agent.deb || { echo 'Fixing dependencies...'; sudo apt-get install -f -y; sudo dpkg -i /tmp/amazon-cloudwatch-agent.deb; }",
      "rm -f /tmp/amazon-cloudwatch-agent.deb",
      "sudo systemctl enable amazon-cloudwatch-agent || { echo 'Failed to enable CloudWatch Agent'; exit 1; }",
      "command -v /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl && echo 'CloudWatch Agent installed successfully' || { echo 'CloudWatch Agent binary not found'; exit 1; }",
      # Continue with app setup
      "sudo /tmp/app_setup.sh || { echo 'app_setup.sh failed'; exit 1; }",
      "sudo /tmp/systemd_setup.sh || { echo 'systemd_setup.sh failed'; exit 1; }",
      "sudo systemctl daemon-reload || { echo 'daemon-reload failed'; exit 1; }",
      "sudo systemctl enable csye6225.service || { echo 'enable csye6225.service failed'; exit 1; }",
      "echo 'Provisioning completed'"
    ]
  }
}