# Validator Environment Setup (Ubuntu 22.04)

This guide provides the detailed, step-by-step commands to configure a secure validator environment from a fresh Ubuntu 22.04 server.

## 1. Initial Server Setup

These commands set up a dedicated, non-root user for running the validator, which is a critical security practice.

```bash
# Create the solana group
sudo groupadd solana

# Create the solana user with a home directory and bash shell
sudo useradd -r -g solana -d /home/solana -s /bin/bash solana

# Create the home directory and set appropriate permissions
sudo mkdir -p /home/solana
sudo chown -R solana:solana /home/solana
```

## 2. System & SSH Hardening

This section disables password-based and root logins, enforcing key-based authentication only.

```bash
# Edit the SSH daemon configuration
sudo nano /etc/ssh/sshd_config
```

Find and **change** the following lines in `sshd_config`. If they are commented out, uncomment them.

```ini
# Change from 'yes' to 'no'
PasswordAuthentication no

# Change from 'yes' to 'prohibit-password' or 'no'
PermitRootLogin no

# Ensure this is set to 'yes'
PubkeyAuthentication yes
```

After saving the file, restart the SSH service to apply the changes:

```bash
# Reload the configuration
sudo systemctl restart sshd
```

**Warning:** Ensure your SSH key is correctly installed in `~/.ssh/authorized_keys` before doing this, or you will be locked out.

## 3. Solana Installation

Install the Solana CLI tool suite. This will be installed for the root user initially.

```bash
sh -c "$(curl -sSfL https://release.solana.com/stable/install)"

# Add Solana to the system's PATH. You may want to add this to /etc/profile.d/
export PATH="/root/.local/share/solana/install/active_release/bin:$PATH"

# Verify installation
solana --version
```

## 4. Key Management & Generation

All keys will be generated and stored in the `/home/solana/keys` directory. **Always use a strong passphrase.**

```bash
# Create the keys directory as the solana user
sudo -u solana mkdir -p /home/solana/keys

# 1. Validator Identity Keypair
# This is the main identity of your validator on the network.
sudo -u solana solana-keygen new --passphrase ASK -o /home/solana/keys/validator-keypair.json

# 2. Vote Account Keypair
# This keypair is used to sign votes.
sudo -u solana solana-keygen new --passphrase ASK -o /home/solana/keys/vote-account-keypair.json

# 3. Authorized Voter Keypair
# This keypair has the authority to submit votes on behalf of your validator.
# Keeping it separate allows for more advanced security setups (e.g., hot/cold wallets).
sudo -u solana solana-keygen new --passphrase ASK -o /home/solana/keys/authorized-voter-keypair.json
```

**CRITICAL: Backup your seed phrases and passphrases securely offline. Do not store them on the server.**

Finally, set strict permissions on the key files to ensure only the `solana` user can read them:

```bash
sudo chown -R solana:solana /home/solana/keys
sudo chmod 0600 /home/solana/keys/*.json
```

## 5. Systemd Service Setup

With the keys generated, you can now deploy and start the validator service.

```bash
# Copy the service file to the systemd directory
sudo cp <path_to_repo>/systemd/solana-validator.service /etc/systemd/system/

# Reload systemd to recognize the new service
sudo systemctl daemon-reload

# Enable the service to start on boot and start it now
sudo systemctl enable --now solana-validator

# Check the status and follow the logs
journalctl -u solana-validator -f
```
