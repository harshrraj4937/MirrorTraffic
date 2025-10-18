#!/bin/bash

# Set defaults if not provided
PROD_SERVER_HOST=${PROD_SERVER_HOST:-"host.docker.internal"}
PROD_SERVER_PORT=${PROD_SERVER_PORT:-"8080"}
MIRROR_SERVER_URL=${MIRROR_SERVER_URL:-"http://host.docker.internal:8081"}

echo "=========================================="
echo "HAProxy Traffic Mirror Configuration"
echo "=========================================="
echo "Production Server: ${PROD_SERVER_HOST}:${PROD_SERVER_PORT}"
echo "Mirror Server: ${MIRROR_SERVER_URL}"
echo "HAProxy Port: 8080"
echo "Stats Page: http://localhost:8404/stats"
echo "=========================================="

# Replace placeholders in haproxy config
sed -e "s/PROD_SERVER_HOST/$PROD_SERVER_HOST/g" \
    -e "s/PROD_SERVER_PORT/$PROD_SERVER_PORT/g" \
    /usr/local/etc/haproxy/haproxy-template.cfg > /usr/local/etc/haproxy/haproxy.cfg

echo "Generated HAProxy configuration:"
echo "---"
grep -A 2 "server prod1" /usr/local/etc/haproxy/haproxy.cfg
echo "---"

echo ""
echo "Starting spoa-mirror agent..."
/usr/local/bin/spoa-mirror \
    --runtime=0 \
    --port=12345 \
    --mirror-url=${MIRROR_SERVER_URL} &

SPOA_PID=$!

# Wait for spoa-mirror to start
sleep 3

# Check if spoa-mirror is still running
if ps -p $SPOA_PID > /dev/null; then
    echo "✅ spoa-mirror agent started successfully (PID: $SPOA_PID)"
else
    echo "❌ Failed to start spoa-mirror agent"
    exit 1
fi

echo ""
echo "Starting HAProxy..."
haproxy -f /usr/local/etc/haproxy/haproxy.cfg -db

