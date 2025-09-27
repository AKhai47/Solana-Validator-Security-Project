# Attack Runbook: Key Compromise Attempt

This runbook demonstrates how to protect validator keypairs using strict file permissions and how to detect access attempts using the Linux audit daemon (`auditd`).

### Objective

To show that even if an attacker gains limited access to the server, proper file permissions can prevent key theft, and `auditd` can log the attempt.

### 1. Setup: Configure Auditing

First, we will install and configure `auditd` to monitor the validator keys directory.

1.  **Install `auditd` on the Validator VM:**
    ```bash
    sudo apt-get update
    sudo apt-get install -y auditd
    ```

2.  **Add an audit rule:**
    -   Create a new rule file for our validator.
    ```bash
    sudo nano /etc/audit/rules.d/solana.rules
    ```
    -   Add the following line to the file. This tells `auditd` to watch the `/home/solana/keys` directory for any write, read, or attribute change (`wra`) and to tag these events with the key `solana-keys`.
    ```
    -w /home/solana/keys/ -p wra -k solana-keys
    ```

3.  **Load the new rule:**
    ```bash
    # This command loads all rules into the audit daemon
    sudo augenrules --load

    # Verify the rule is loaded
    sudo auditctl -l | grep solana-keys
    # Expected output: -w /home/solana/keys -p wra -k solana-keys
    ```

### 2. Baseline Measurement

Ensure your key files have the correct, strict permissions.

```bash
# As root or your sudo user
ls -l /home/solana/keys/
```

The output should show permissions of `-rw-------` (which is `600`) and the owner/group as `solana solana`.

### 3. Execution (Simulating the Attack)

This simulation has two parts: a failed attempt and a successful one after a misconfiguration.

**Part A: The Attacker Fails**

1.  From your own user account (not `solana`), try to read a key file. This simulates an attacker who has gained shell access as a non-privileged user.
    ```bash
    cat /home/solana/keys/validator-keypair.json
    # Expected output: cat: /home/solana/keys/validator-keypair.json: Permission denied
    ```
    The attempt fails because of the `600` permissions. The `solana` user is the only non-root user who can read it.

**Part B: The "Mistake" and Successful Attack**

1.  An administrator now makes a mistake and sets world-readable permissions on a key.
    ```bash
    sudo chmod 644 /home/solana/keys/validator-keypair.json
    ```

2.  The attacker tries again from their own user account.
    ```bash
    cat /home/solana/keys/validator-keypair.json
    # Expected output: The contents of the key file are displayed.
    ```
    The key is now compromised.

### 4. Observation (Detection)

Even though the key was stolen in Part B, `auditd` was watching. We can now find evidence of the activity.

```bash
# Search the audit log for any events tagged with our key 'solana-keys'
sudo ausearch -k solana-keys
```

You will see log entries for:
-   The failed `cat` attempt in Part A.
-   The `chmod` command that changed the permissions.
-   The successful `cat` attempt in Part B.

Each log entry shows the command executed (`exe=...`), the user who ran it (`uid=...`), and the result (`success=yes/no`). This provides a clear audit trail of the compromise.

### 5. Mitigation (The Fix)

The primary mitigation is enforcing correct permissions. The `auditd` log provides the evidence needed for an incident response.

1.  **Restore correct permissions:**
    ```bash
    sudo chmod 600 /home/solana/keys/validator-keypair.json
    ```

2.  **Passphrase as a Failsafe**: This scenario highlights the importance of using a strong passphrase on your keys. Even though the attacker read the file in Part B, they would still need to crack the passphrase to actually use the key.

### 6. Re-test

After restoring permissions, repeat the `cat` command from the attacker's user account. It will once again fail with "Permission denied".

### 7. Metrics to Screenshot

-   **Permissions**: `ls -l` output showing the "bad" `644` permissions and the corrected `600` permissions.
-   **Detection**: A screenshot of the `ausearch` output showing the log entries for the `chmod` and the successful `cat`.
-   **Prevention**: A screenshot of the terminal showing the `cat` command failing after permissions are fixed.
