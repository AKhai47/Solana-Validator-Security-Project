# Attack Runbook: Disk Exhaustion

This runbook demonstrates how a misconfigured validator can exhaust all available disk space, leading to a crash. It highlights the importance of the `--limit-ledger-size` flag and disk space monitoring.

### Objective

To simulate a disk-full event caused by an unbounded ledger, observe the failure mode, and apply the correct mitigation.

### 1. Setup (The "Mistake")

The misconfiguration is removing the ledger size limit from the validator's startup parameters.

1.  **Modify the systemd service on the Validator VM:**
    -   Edit `/etc/systemd/system/solana-validator.service`.
    -   Find the line with `--limit-ledger-size` and comment it out or remove it.
        ```diff
        # ... other flags ...
        --full-rpc-api \
        - --limit-ledger-size 50000000 \
        --wal-recovery-mode skip_any_corrupted_record
        ```

2.  **Apply changes:**
    ```bash
    sudo systemctl daemon-reload
    sudo systemctl restart solana-validator
    ```

### 2. Baseline Measurement

Before the attack, check the disk usage. The ledger directory will be `/home/solana/ledger`.

```bash
# Check overall disk usage
df -h

# Check the size of the ledger directory
du -sh /home/solana/ledger
```

In Grafana, the "System: Disk I/O" and a disk usage panel (if you've added one) should be stable.

### 3. Execution

This is a passive attack. The "attack" is simply letting the validator run without a ledger limit. There are two ways to execute this:

**Method A: The Realistic Way (Slow)**

-   Simply wait. Depending on network activity, the ledger will grow continuously. This could take many hours or days to fill a large disk.

**Method B: The Simulated Way (Fast)**

-   From the **Validator VM**, we can manually create a large file to quickly fill up the disk, simulating the effect of a large ledger.

```bash
# This command creates a 20GB file instantly in the ledger directory.
# Adjust the size based on your available disk space.
# Make sure the size is large enough to trigger a low-disk-space condition.

sudo fallocate -l 20G /home/solana/ledger/fake_ledger_growth.dat

# Verify the disk is now nearly full
df -h
```

### 4. Observation

1.  **Monitor Disk Space**: Run `df -h` repeatedly. You will see the available space shrink.
2.  **Check Logs**: The validator will eventually fail. Check the logs for I/O errors or messages about being unable to write to disk.
    ```bash
    journalctl -u solana-validator -f
    # Look for errors like "No space left on device"
    ```
3.  **Check Grafana**: The disk usage panel will climb towards 100%. The validator health panels (Slot Lag, Peers) will flatline or show errors once the process crashes.

### 5. Mitigation (The Fix)

1.  **Stop the validator:**
    ```bash
    sudo systemctl stop solana-validator
    ```

2.  **Clean up (if using Method B):**
    ```bash
    sudo rm /home/solana/ledger/fake_ledger_growth.dat
    ```

3.  **Re-apply the ledger limit:**
    -   Edit `/etc/systemd/system/solana-validator.service` and restore the `--limit-ledger-size` flag.
        ```diff
        # ... other flags ...
        --full-rpc-api \
        + --limit-ledger-size 50000000 \
        --wal-recovery-mode skip_any_corrupted_record
        ```

4.  **Restart the validator:**
    ```bash
    sudo systemctl daemon-reload
    sudo systemctl start solana-validator
    ```
    The validator will now automatically purge old ledger data to stay within the configured limit.

5.  **Proactive Mitigation (Monitoring):**
    -   In Grafana, configure an alert on your disk usage panel to trigger when usage exceeds a threshold (e.g., 85%). This provides an early warning before a crash occurs.

### 6. Re-test

With the `--limit-ledger-size` flag restored, monitor the ledger size over time with `du -sh /home/solana/ledger`. It should now stabilize and not grow indefinitely.

### 7. Metrics to Screenshot

-   **Before**: `df -h` output showing plenty of free space.
-   **During**: `df -h` output showing critical disk usage (e.g., >95% full).
-   **Logs**: A screenshot of the `journalctl` output showing the "No space left on device" error.
-   **After**: `du -sh /home/solana/ledger` output showing the ledger size is stable and within limits.
