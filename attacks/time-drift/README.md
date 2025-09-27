# Attack Runbook: Time Drift

This runbook demonstrates the impact of system clock desynchronization on a Solana validator. Accurate time is critical for consensus.

### Objective

To show how time drift affects validator operations and how to use `chrony` and Prometheus metrics to monitor and correct it.

### 1. Setup: Configure Time Sync

We will use `chrony`, a modern and robust NTP implementation, to manage system time.

1.  **Install `chrony` on the Validator VM:**
    ```bash
    sudo apt-get update
    sudo apt-get install -y chrony
    ```

2.  **Ensure the service is running:**
    ```bash
    sudo systemctl enable --now chrony
    ```

### 2. Baseline Measurement

1.  **Check `chrony` status:**
    -   The `chronyc tracking` command provides a snapshot of the system clock's accuracy.
    ```bash
    chronyc tracking
    ```
    -   Look for `System time`. It should be a very small number of seconds slow or fast of NTP server time.

2.  **Check Grafana:**
    -   The `node_exporter` provides a `node_timex_offset_seconds` metric.
    -   Add a new panel to your Grafana dashboard for this metric. It should be stable and very close to zero.

### 3. Execution (The "Mistake")

We will simulate a time drift event by stopping the time synchronization service and manually setting the clock incorrectly.

1.  **Stop `chrony`:**
    ```bash
    sudo systemctl stop chrony
    ```

2.  **Manually set the clock:**
    -   Set the clock forward by 30 seconds. A large, sudden jump can cause significant issues.
    ```bash
    sudo date -s "+30 seconds"
    ```

### 4. Observation

1.  **Check Validator Logs**: This is the most critical place to look. The validator will immediately notice the time discrepancy.
    ```bash
    journalctl -u solana-validator -f
    ```
    -   You will likely see warnings like `WARN solana_core::replay_stage] Slot 123456 is in the future` or other timestamp-related errors. The validator may stop voting or processing transactions as it can't agree with the rest of the network on the current time.

2.  **Check Grafana**: The `node_timex_offset_seconds` panel will show a large spike, clearly indicating the 30-second offset.

### 5. Mitigation (The Fix)

The mitigation is to re-enable and trust our NTP service to correct the clock.

1.  **Restart `chrony`:**
    ```bash
    sudo systemctl start chrony
    ```

2.  **Observe the correction:**
    -   `chrony` will not snap the time back instantly, as that can cause other system problems. It will gradually "slew" the clock back to the correct time.
    -   Run `chronyc tracking` periodically. You will see the "System time" offset gradually decrease.
    -   The Grafana panel will also show the `node_timex_offset_seconds` metric slowly returning to zero.

3.  **Proactive Mitigation (Monitoring):**
    -   In Grafana, set an alert on the `node_timex_offset_seconds` panel. Trigger an alert if the absolute value of the offset is greater than a small threshold (e.g., `> 0.5` for 500ms) for more than a few minutes.

### 6. Re-test

Once `chrony` has stabilized the clock (System time is back to a few milliseconds), the validator logs should stop producing time-related warnings, and normal operation will resume.

### 7. Metrics to Screenshot

-   **Logs**: A screenshot of the `journalctl` output showing the time-related warnings during the drift.
-   **Grafana**: A dashboard screenshot of the `node_timex_offset_seconds` panel showing the spike and the gradual recovery.
-   **Chrony**: `chronyc tracking` output showing the large offset and, later, the corrected small offset.
