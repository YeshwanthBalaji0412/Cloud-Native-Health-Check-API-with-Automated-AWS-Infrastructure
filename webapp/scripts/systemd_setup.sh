#!/bin/bash
set -e  # Exit on error

SERVICE_NAME="csye6225"
SERVICE_FILE_SRC="/tmp/csye6225.service"
SERVICE_FILE_DEST="/etc/systemd/system/$SERVICE_NAME.service"

echo "Copying Systemd service file..."
if [ -f "$SERVICE_FILE_SRC" ]; then
    sudo cp "$SERVICE_FILE_SRC" "$SERVICE_FILE_DEST"
    echo "Service file copied to $SERVICE_FILE_DEST"
else
    echo "ERROR: Service file not found at $SERVICE_FILE_SRC"
    exit 1
fi

echo "Setting permissions..."
sudo chmod 644 "$SERVICE_FILE_DEST"

echo "Reloading systemd daemon..."
sudo systemctl daemon-reload

echo "Enabling service..."
sudo systemctl enable "$SERVICE_NAME"


echo "Systemd setup completed!"