# System Architecture

This document describes the components of the validator security simulation environment.

## Component Overview

-   **Validator VM**: The primary machine, running Ubuntu 22.04. It hosts the `solana-validator` process, `node_exporter` for metrics, and is the main target for hardening and attacks.
-   **Attacker VM**: A separate machine used to launch external attacks, such as DoS floods. This isolates the attack tools from the target environment.
-   **Monitoring Stack**: Prometheus and Grafana running in Docker containers. For this project, it can be run on the Validator VM or a separate, optional Monitor VM.
-   **Your IP**: Your local machine, which is the only location granted SSH access through the firewall.

## Network Diagram

The diagram below illustrates the intended network traffic flow. All traffic is denied by default, with explicit rules to allow only necessary communication.

```text
+-------------------------+
|      Your Machine       |
| (Admin Workstation)     |
+-------------------------+
           |
           | SSH (TCP 22)
           v
+--------------------------------------------------------------------+
|                               VALIDATOR VM                         |
| +----------------------------------------------------------------+ |
| |                            Firewall (UFW)                      | |
| +----------------------------------------------------------------+ |
|           ^                          ^                 ^           |
|           |                          |                 |           |
|     Gossip/TPU (UDP 8000-10000)      |           Metrics (TCP 9100)  |
|           |                          |                 |           |
| +-----------------+        +-------------------+ +-----------------+ |
| |  Attacker VM    |        | solana-validator  | | node_exporter   | |
| | (hping3, etc.)  |------->| (RPC on 127.0.0.1)| | (Host Service)  | |
| +-----------------+        +-------------------+ +-----------------+ |
|                                      |                 |           |
|                                      +-----------------+           |
|                                      (Scrapes metrics)             |
|                                                v                   |
|                                +---------------------------------+ |
|                                |  Monitoring (Docker)            | |
|                                |  - Prometheus (9090)            | |
|                                |  - Grafana (3000)               | |
|                                +---------------------------------+ |
+--------------------------------------------------------------------+
```

## Narrative Flow

1.  **Admin Access**: The administrator connects from a trusted IP (`Your Machine`) to the `Validator VM` via SSH on port 22.
2.  **Validator Operation**: The `solana-validator` process runs as a non-root user (`solana`). It binds its RPC ports to `127.0.0.1` to prevent external access. It communicates with the Solana cluster for gossip and transaction processing over UDP ports `8000-10000`.
3.  **Attack Simulation**: The `Attacker VM` sends traffic (e.g., UDP packets from `hping3`) to the validator's public-facing gossip/TPU ports to simulate a DoS attack.
4.  **Metrics Collection**: `node_exporter` runs on the host, collecting system metrics (CPU, RAM, disk, network). Prometheus, running inside Docker, scrapes these metrics from `host.docker.internal:9100`.
5.  **Visualization**: Grafana, also in Docker, connects to Prometheus as a data source, allowing visualization of validator health and performance before, during, and after attacks.
