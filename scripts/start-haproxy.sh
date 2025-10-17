#!/bin/bash

echo "Starting spoa-mirror agent..."
/usr/local/bin/spoa-mirror \
    --runtime=0 \
    --port=12345 \
    --mirror-url=http://test-server:8081 &

# Wait a bit for the agent to start
sleep 3

echo "Starting HAProxy..."
haproxy -f /usr/local/etc/haproxy/haproxy.cfg -db

