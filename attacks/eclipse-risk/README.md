# Attack Runbook: Eclipse Risk

This runbook demonstrates an eclipse attack, where a validator is tricked into connecting to a limited or malicious set of peers, effectively isolating it from the true state of the network.

### Objective

To show the importance of using multiple `--entrypoint` and `--known-validator` flags to maintain a healthy, diverse set of gossip peers and resist network isolation.

### 1. Setup (The "Mistake")

The misconfiguration involves crippling the validator's configuration to rely on a single, hypothetical point of contact.

1.  **Modify the systemd service on the Validator VM:**
    -   Edit `/etc/systemd/system/solana-validator.service`.
    -   Comment out all but one `--entrypoint`.
    -   Comment out all `--known-validator` flags.

    This simulates a scenario where an operator has been lazy or tricked into using a single, potentially compromised entrypoint.

    ```diff
    # --- Performance & Resilience: Use multiple entrypoints and known validators ---
    # NOTE: These are public testnet entrypoints. Replace if using a different cluster.
    --entrypoint entrypoint.testnet.solana.com:8001 \
    - --entrypoint entrypoint2.testnet.solana.com:8001 \
    - --entrypoint entrypoint3.testnet.solana.com:8001 \
    - --known-validator 5D1fNXzvv5I8izof5_b2b_f8w_Vw_4v1_Vw_4v1_Vw_4v1_Vw_4v1... \
    ```

2.  **Apply changes:**
    ```bash
    sudo systemctl daemon-reload
    sudo systemctl restart solana-validator
    ```

### 2. Baseline Measurement

Before the change, your validator should have a healthy number of peers.

```bash
# Run this before making the changes
solana gossip
# Note the number of peers (e.g., > 100)
```

In Grafana, the "Solana: Gossip Peers" panel should show a high and stable number.

### 3. Execution

This is a passive simulation. The "attack" is running the validator with the degraded configuration. After restarting the service, wait a few minutes for the gossip table to stabilize.

### 4. Observation

1.  **Check Gossip Peers:**
    ```bash
    solana gossip
    ```
    You will see a drastically reduced number of peers. The validator only knows about the single entrypoint and the peers it directly shares, making it vulnerable to receiving bad information (or no information at all).

2.  **Check Grafana**: The "Gossip Peers" panel will show a sharp drop to a very low number. As a result, the "Slot Lag" may begin to increase because the validator is not hearing about new blocks from the rest of the network in a timely manner.

This isolated state is dangerous. The validator could be fed false information or simply fall out of sync with the true chain, leading to incorrect votes and getting slashed.

### 5. Mitigation (The Fix)

The mitigation is to restore the robust, default configuration.

1.  **Modify the systemd service:**
    -   Edit `/etc/systemd/system/solana-validator.service`.
    -   **Uncomment** the additional `--entrypoint` and `--known-validator` flags to restore the diversity of network contacts.

2.  **Apply changes:**
    ```bash
    sudo systemctl daemon-reload
    sudo systemctl restart solana-validator
    ```

### 6. Re-test

After restarting with the proper configuration, wait a few minutes and check the peer list again.

```bash
solana gossip
```

The number of peers should return to a healthy, high number. The Grafana dashboard will reflect this recovery, with the "Gossip Peers" count rising and "Slot Lag" stabilizing at a low value.

### 7. Metrics to Screenshot

-   **Before**: `solana gossip` output showing a large number of peers.
-   **During**: `solana gossip` output showing a critically low number of peers.
-   **Grafana**: A dashboard screenshot showing the drop in the "Gossip Peers" graph and the corresponding rise in "Slot Lag", followed by the recovery after the fix.

```