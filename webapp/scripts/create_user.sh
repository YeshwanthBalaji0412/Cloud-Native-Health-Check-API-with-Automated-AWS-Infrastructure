#!/bin/bash
set -e  # Exit on error

echo "Creating non-login system user 'csye6225'..."

# Check if the group already exists
if ! getent group csye6225 >/dev/null; then
    sudo groupadd -r csye6225
    echo "Group 'csye6225' created successfully."
else
    echo "Group 'csye6225' already exists, skipping creation."
fi

# Check if the user already exists
if ! id "csye6225" &>/dev/null; then
    sudo useradd -r -M -s /usr/sbin/nologin -g csye6225 csye6225
    echo "User 'csye6225' created successfully."
else
    echo "User 'csye6225' already exists, skipping creation."
fi
