#!/bin/bash

echo "Starting spoa-mirror agent..."
/usr/local/bin/spoa-mirror \
    -p 12345 \
    -m http://test-server:8081 \
    -r 100 \
    -d &

# Wait a bit for the agent to start
sleep 2

echo "Starting HAProxy..."
haproxy -f /usr/local/etc/haproxy/haproxy.cfg -db

