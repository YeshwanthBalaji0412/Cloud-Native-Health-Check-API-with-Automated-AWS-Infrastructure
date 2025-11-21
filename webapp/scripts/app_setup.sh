#!/bin/bash
set -e

APP_DIR="/opt/csye6225"
WEBAPP_DIR="$APP_DIR/webapp"
ZIP_FILE="/tmp/webapp.zip"

echo "Creating application directory..."
sudo mkdir -p "$WEBAPP_DIR" 

echo "Copying application artifact..."
sudo cp "$ZIP_FILE" "$WEBAPP_DIR/webapp.zip" 

echo "Extracting application..."
sudo unzip -o "$WEBAPP_DIR/webapp.zip" -d "$WEBAPP_DIR/"
sudo rm -f "$WEBAPP_DIR/webapp.zip"

if [ -d "$WEBAPP_DIR/webapp" ]; then
  echo "Fixing extraction structure..."
  sudo mv "$WEBAPP_DIR/webapp/"* "$WEBAPP_DIR/" 
  sudo rm -rf "$WEBAPP_DIR/webapp"
fi

if [ ! -d "$WEBAPP_DIR/src" ]; then
  echo "ERROR: src directory not found in $WEBAPP_DIR after extraction"
  exit 1
fi

echo "Setting ownership to user 'csye6225'..."
sudo chown -R csye6225:csye6225 "$APP_DIR" 
sudo chmod -R 755 "$APP_DIR"

echo "Installing application dependencies..."
cd "$WEBAPP_DIR/src" 
sudo -u csye6225 npm install --production 

# Ensure csye6225 user can write to /var/log/ for logging
echo "Setting permissions for log directory..."
sudo mkdir -p /var/log
sudo chown csye6225:csye6225 /var/log
sudo chmod 755 /var/log

echo "Application setup completed successfully!"