#!/usr/bin/env bash

# Exit immediately if a command exits with a non-zero status
set -e

# Visual formatting indicators
INFO="\033[1;34m[INFO]\033[0m"
SUCCESS="\033[1;32m[SUCCESS]\033[0m"
ERROR="\033[1;31m[ERROR]\033[0m"

echo -e "${INFO} Starting automated Salt Master installation for Ubuntu 24.04 ARM64..."

# 1. Enforce root privileges
if [ "$EUID" -ne 0 ]; then
    echo -e "${ERROR} Please run this script using sudo or as the root user."
    exit 1
fi

# 2. Complete environmental cleanup of old/failed installations
echo -e "${INFO} Purging old repository files and broken pip configurations..."
rm -f /etc/apt/sources.list.d/salt*
rm -f /tmp/bootstrap-salt.log
apt-get clean
if command -v pip &> /dev/null; then
    pip uninstall salt -y --break-system-packages &> /dev/null || true
fi

# 3. Create keyrings folder infrastructure
mkdir -p /etc/apt/keyrings

# 4. Fetch the authenticated signing key over HTTPS (Bypassing network firewalls)
echo -e "${INFO} Downloading and formatting Broadcom Salt public security key..."
curl -fsSL https://packages.broadcom.com/artifactory/api/security/keypair/SaltProjectKey/public | gpg --dearmor -o /etc/apt/keyrings/salt-archive-keyring.gpg

# 5. Register the stable production repository map for ARM64
echo -e "${INFO} Registering Salt repository configurations..."
echo "deb [signed-by=/etc/apt/keyrings/salt-archive-keyring.gpg arch=arm64] https://packages.broadcom.com/artifactory/saltproject-deb stable main" | tee /etc/apt/sources.list.d/salt.list

# 6. Synchronize package index indices and install the Salt Master binary
echo -e "${INFO} Synchronizing apt tables and deploying Salt Master..."
apt-get update -y
apt-get install salt-master -y

# 7. Configure firewall to allow Minion network traffic
if command -v ufw &> /dev/null && ufw status | grep -q "Status: active"; then
    echo -e "${INFO} Configuring UFW firewall rules..."
    ufw allow 4505/tcp comment 'SaltStack Publisher'
    ufw allow 4506/tcp comment 'SaltStack Request Server'
    ufw reload
fi

# 8. Activate and enable the system background daemon service
echo -e "${INFO} Starting background system services..."
systemctl daemon-reload
systemctl enable salt-master
systemctl restart salt-master

# 9. Verify installation layout status
hash -r
SALT_VER=$(salt --version 2>/dev/null || echo "Unknown")

echo -e "\n${SUCCESS} Salt Master installation has completed successfully!"
echo -e "${INFO} Core Binary Output: ${SALT_VER}"