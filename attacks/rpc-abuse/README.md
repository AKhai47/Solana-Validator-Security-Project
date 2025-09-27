# Attack Runbook: RPC Abuse

This runbook demonstrates why a validator's RPC port should never be exposed directly to the public internet.

### Objective

To simulate a resource exhaustion attack by sending a high volume of expensive RPC requests to a temporarily exposed RPC endpoint. The goal is to observe the immediate, severe impact on the validator's CPU and memory.

### 1. Setup (The "Mistake")

This setup involves intentionally misconfiguring the validator to expose its RPC port. **This is what you should NOT do in production.**

-   **Target**: Validator VM
-   **Attacker**: Attacker VM
-   **Tools**: `bombardier` on the Attacker VM, Grafana.

**A) Install `bombardier` on the Attacker VM:**
```bash
sudo apt-get update
sudo apt-get install -y snapd
sudo snap install bombardier
```

**B) Expose the RPC Port on the Validator VM:**

1.  **Modify the systemd service:**
    -   Edit `/etc/systemd/system/solana-validator.service`.
    -   Change `--rpc-bind-address 127.0.0.1` to `--rpc-bind-address 0.0.0.0`.

2.  **Modify the firewall:**
    -   Edit `/etc/nftables.conf`.
    -   Add a rule to the `input` chain to allow traffic to the RPC port (8899):
        ```diff
        # --- Allow Prometheus Node Exporter (from localhost) ---
        ip saddr 127.0.0.1 tcp dport 9100 accept

        # --- [TEMP] Allow Public RPC for attack simulation ---
        + tcp dport 8899 accept

        # --- Solana TPU/Gossip Ports ---
        ```

3.  **Apply changes:**
    ```bash
    # Reload firewall
    sudo nft -f /etc/nftables.conf

    # Reload and restart validator service
    sudo systemctl daemon-reload
    sudo systemctl restart solana-validator
    ```

### 2. Baseline Measurement

Before the attack, check Grafana. The "System: CPU Usage" and "System: Memory Usage" panels should be at a stable, baseline level.

### 3. Execution

From the **Attacker VM**, run the `run_attack.sh` script. This will bombard the validator's public RPC endpoint with `getEpochInfo` requests, which is a moderately expensive call.

-   **Target IP**: Replace `VALIDATOR_IP` with your Validator VM's public IP.

```bash
# On the Attacker VM
cd attacks/rpc-abuse

# Make the script executable
chmod +x run_attack.sh

# Run the attack
# Usage: ./run_attack.sh <TARGET_IP>
./run_attack.sh VALIDATOR_IP
```

### 4. Observation

While the attack is running, watch the Grafana dashboard. You will see an immediate and dramatic spike in **CPU and Memory Usage**. The validator process (`solana-validator`) will likely be consuming 100% of one or more CPU cores.

This demonstrates how easily an unprotected RPC endpoint can lead to resource exhaustion, impacting the validator's ability to perform its primary duties of voting and processing transactions.

Stop the attack with `Ctrl+C` after 1-2 minutes.

### 5. Mitigation (The Fix)

The mitigation is to revert the insecure changes and restore our hardened state.

1.  **Modify the systemd service:**
    -   Edit `/etc/systemd/system/solana-validator.service`.
    -   Change `--rpc-bind-address 0.0.0.0` back to `--rpc-bind-address 127.0.0.1`.

2.  **Modify the firewall:**
    -   Edit `/etc/nftables.conf`.
    -   **Remove** the `tcp dport 8899 accept` rule.

3.  **Apply changes:**
    ```bash
    sudo nft -f /etc/nftables.conf
    sudo systemctl daemon-reload
    sudo systemctl restart solana-validator
    ```

### 6. Re-test

After reverting the changes, the RPC port is no longer public. If you try to run the attack script again, it will fail to connect. The validator's CPU and Memory will remain at their normal baseline.

This confirms the effectiveness of binding RPC to localhost as a primary security control.

### 7. Metrics to Screenshot

-   **Before**: Screenshot of Grafana showing baseline CPU/Memory usage.
-   **During**: Screenshot of Grafana showing CPU/Memory usage spiking to near 100% during the attack.
