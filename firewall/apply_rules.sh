#!/bin/bash
# This script installs and configures nftables for the validator.

set -e

# Ensure the script is run as root
if [ "$(id -u)" -ne 0 ]; then
    echo "This script must be run as root. Please use sudo." >&2
    exit 1
fi

# Path to the configuration file in the repository
NFT_CONFIG_SRC="./firewall/nftables.conf"
NFT_CONFIG_DEST="/etc/nftables.conf"

if [ ! -f "$NFT_CONFIG_SRC" ]; then
    echo "Error: nftables.conf not found at $NFT_CONFIG_SRC" >&2
    echo "Please run this script from the root of the repository." >&2
    exit 1
fi

# --- Main Script ---

echo "[+] Installing nftables..."
apt-get update
apt-get install -y nftables

echo "[+] Disabling and stopping UFW to prevent conflicts..."
# systemctl disable --now ufw
# ufw --force reset

echo "[+] Copying nftables configuration..."
# IMPORTANT: Remember to edit nftables.conf to set your trusted SSH IP!
cp "$NFT_CONFIG_SRC" "$NFT_CONFIG_DEST"

echo "[+] Enabling and starting nftables service..."
systemctl enable --now nftables

echo "[+] Firewall rules applied. Verifying ruleset..."

# Display the active ruleset
nft list ruleset

echo "
Firewall setup complete. 
Remember to edit /etc/nftables.conf if you need to change your SSH IP address.
"
