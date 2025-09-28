# Blockchain Validator Security Simulation (Solana Testnet)

This project is a practical laboratory for exploring the security of blockchain infrastructure by running and defending a Solana validator on the public testnet. Rather than simply reading about validator security, you’ll build and harden a live node, simulate real-world attack vectors, and measure how well your defenses hold up.

Through this project you will:

- **Deploy** a Solana testnet validator on a fresh Ubuntu server or cloud VM.
- **Harden** the host system with Linux security best practices (firewalling, key-based authentication, minimal privileges, service isolation).
- **Simulate Attacks** such as unauthorized access attempts, denial-of-service, or misconfiguration exploits in a controlled environment.
- **Monitor and Measure** performance, availability, and exposure using built-in Solana tools and external metrics.
- **Document Findings** on attack surface reduction, mitigation steps, and lessons learned for running production-grade validators.

The end goal is to provide a repeatable blueprint for standing up a secure Solana validator, testing its resilience, and understanding the security trade-offs inherent in blockchain infrastructure operations.

## Quickstart (Ubuntu 22.04)

**Note:** These steps are for a fresh VM. The scripts will install software and configure system settings.

1.  **Clone the Repository:**
    ```bash
    git clone <repo-url>
    cd solana-validator-security-sim
    ```

2.  **Provision Infrastructure (Manual for now):**
    - Create a cloud VM (e.g., Azure B4ms or equivalent) running Ubuntu 22.04.
    - Ensure you have SSH key-based access.

3.  **Apply Firewall Rules:**
    - **Important:** Edit `firewall/nftables.conf` and replace `YOUR_IP_HERE` with your personal IP address.
    ```bash
    # Review the script first, then execute from the repo root
    sudo bash firewall/apply_rules.sh
    ```

4.  **Install Solana:**
    ```bash
    # This script installs the latest stable Solana tool suite
    sh -c "$(curl -sSfL https://release.solana.com/stable/install)"
    export PATH="/root/.local/share/solana/install/active_release/bin:$PATH"
    ```

5.  **Configure and Start the Validator:**
    - Generate validator keys (follow instructions in `docs/setup.md` - to be created).
    - Copy the systemd service file and start the validator.
    ```bash
    sudo cp systemd/solana-validator.service /etc/systemd/system/
    sudo systemctl daemon-reload
    sudo systemctl enable --now solana-validator
    ```

6.  **Verify:**
    ```bash
    # Check service status
    journalctl -u solana-validator -f --output=cat

    # Check gossip peers
    solana gossip
    ```
