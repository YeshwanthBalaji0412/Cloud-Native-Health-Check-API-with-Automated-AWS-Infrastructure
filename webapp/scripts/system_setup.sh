#!/bin/bash
set -e
echo "Updating system packages..."
sudo apt update -y && sudo apt upgrade -y
echo "Installing required dependencies..."
sudo apt install -y unzip zip curl software-properties-common
echo "Installing Node.js and npm..."
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs
echo "Verifying installations..."
node -v
npm -v
echo "Checking CloudWatch Agent availability (optional)..."
if command -v /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl &> /dev/null; then
  echo "CloudWatch Agent is available."
else
  echo "CloudWatch Agent not found; assuming it’s installed earlier."
fi
echo "System setup complete."