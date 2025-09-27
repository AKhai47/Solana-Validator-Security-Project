# Attack Runbook: DoS Flood on TPU/Gossip

This runbook details the simulation of a Denial-of-Service (DoS) attack targeting the validator's Transaction Processing Unit (TPU) and Gossip ports.

### Objective

To overwhelm the validator's network ports with UDP traffic, causing an increase in slot lag, a drop in peer count, and potential service degradation. We will then apply and verify a mitigation.

### 1. Setup

-   **Target**: Validator VM
-   **Attacker**: Attacker VM
-   **Tools**: `hping3` (or `nping`) on the Attacker VM, `solana-cli` and Grafana on the Validator/Monitor VM.
-   **Prerequisite**: The validator must be running and caught up to the cluster.

Install `hping3` on the Attacker VM:
```bash
sudo apt-get update
sudo apt-get install -y hping3
```

### 2. Baseline Measurement

Before the attack, capture the validator's normal operating state.

1.  **Check Gossip Peers:**
    ```bash
    solana gossip
    # Note the number of connected peers.
    ```

2.  **Check Slot Lag:**
    - Open your Grafana dashboard. Observe the "Solana: Slot Lag" and "Solana: Gossip Peers" panels. They should be stable.
    - Alternatively, from the validator CLI:
    ```bash
    solana-validator --ledger /home/solana/ledger/ monitor
    # Note the "Slot Distance" and "Optimistic Slot" values.
    ```

### 3. Execution

From the **Attacker VM**, run the `run_attack.sh` script. This will start a high-volume UDP flood against the Validator VM's TPU port range.

-   **Target IP**: Replace `VALIDATOR_IP` with your Validator VM's public IP.
-   **Port**: The script will target port 8001 by default, a common TPU port.

```bash
# On the Attacker VM
cd attacks/dos-flood

# Make the script executable
chmod +x run_attack.sh

# Run the attack
# Usage: ./run_attack.sh <TARGET_IP>
./run_attack.sh VALIDATOR_IP
```

### 4. Observation

While the attack is running:

1.  **Check Grafana**: Watch the "Slot Lag" panel. You should see a significant and sustained increase. The "Gossip Peers" panel may show a decrease as the validator struggles to communicate.
2.  **Check `solana gossip`**: You may see fewer peers or have trouble running the command.
3.  **Check Logs**: The validator logs (`journalctl -u solana-validator -f`) may show warnings about processing shreds or failed pings.

Let the attack run for 2-5 minutes to collect sufficient data, then stop it with `Ctrl+C` on the attacker VM.

### 5. Mitigation

We will use `nftables` to apply rate limiting on the Solana ports. This is more modern and performant than UFW's `limit` command.

1.  **Create `nftables.conf`** in the `/firewall` directory with rules to rate-limit incoming UDP packets.
2.  **Apply the rules** on the Validator VM.

*(The content for `nftables.conf` and an updated `ufw.sh` to use it will be provided in the next step as part of the mitigation phase.)*

### 6. Re-test

After applying the `nftables` rate limiting rules:

1.  **Re-run the attack** from the Attacker VM using the same `run_attack.sh` script.
2.  **Observe Grafana again**. The "Slot Lag" should remain low and stable, or recover very quickly. The impact of the DoS flood should be drastically reduced.

### 7. Metrics to Screenshot

To document results for your resume:

-   **Before**: Screenshot of the Grafana dashboard showing low, stable slot lag.
-   **During (No Mitigation)**: Screenshot showing high, erratic slot lag during the first attack.
-   **After (With Mitigation)**: Screenshot showing low, stable slot lag while the second attack is running.
