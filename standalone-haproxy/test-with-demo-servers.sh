#!/bin/bash

echo "================================================"
echo "Testing Standalone HAProxy with Demo Servers"
echo "================================================"

# Check if demo servers are running
echo ""
echo "Step 1: Starting demo servers (production and test)..."
cd ..
docker compose up -d production-server test-server
sleep 5

echo ""
echo "Step 2: Checking demo servers..."
PROD_HEALTH=$(curl -s http://localhost:8080/health 2>/dev/null)
TEST_HEALTH=$(curl -s http://localhost:8081/health 2>/dev/null)

if [ -z "$PROD_HEALTH" ]; then
    echo "❌ Production server not responding on port 8080"
    exit 1
else
    echo "✅ Production server is running"
fi

if [ -z "$TEST_HEALTH" ]; then
    echo "❌ Test server not responding on port 8081"
    exit 1
else
    echo "✅ Test server is running"
fi

echo ""
echo "Step 3: Setting up standalone HAProxy..."
cd standalone-haproxy

# Create .env for local testing
cat > .env << 'EOF'
PROD_SERVER_HOST=host.docker.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://host.docker.internal:8081
HAPROXY_PORT=9080
STATS_PORT=9404
EOF

echo "Configuration created (.env):"
cat .env

echo ""
echo "Step 4: Starting standalone HAProxy..."
docker compose down 2>/dev/null
docker compose up --build -d

echo ""
echo "Step 5: Waiting for HAProxy to start..."
sleep 5

# Check if HAProxy is running
if ! docker ps | grep haproxy-mirror > /dev/null; then
    echo "❌ HAProxy container failed to start"
    docker logs haproxy-mirror
    exit 1
fi

echo "✅ HAProxy container is running"

echo ""
echo "Step 6: Verifying spoa-mirror agent..."
if docker exec haproxy-mirror ps aux | grep spoa-mirror | grep -v grep > /dev/null; then
    echo "✅ spoa-mirror agent is running"
else
    echo "❌ spoa-mirror agent is not running"
    docker logs haproxy-mirror
    exit 1
fi

echo ""
echo "Step 7: Making test request through HAProxy..."
echo "Request: curl http://localhost:9080/api/users"
echo ""

RESPONSE=$(curl -s http://localhost:9080/api/users)
echo "Response: $RESPONSE"

if echo "$RESPONSE" | grep -q "production"; then
    echo "✅ Received response from production server"
else
    echo "❌ Did not receive expected response"
    exit 1
fi

echo ""
echo "Step 8: Checking logs..."
echo ""
echo "--- HAProxy Logs ---"
docker logs haproxy-mirror --tail 20

echo ""
echo "--- Production Server Logs (last 10 lines) ---"
docker logs production-server --tail 10 | grep "api/users"

echo ""
echo "--- Test Server Logs (last 10 lines) ---"
docker logs test-server --tail 10 | grep "api/users"

echo ""
echo "================================================"
echo "✅ SUCCESS! Traffic mirroring is working!"
echo "================================================"
echo ""
echo "Next steps:"
echo "1. View HAProxy stats: http://localhost:9404/stats (admin/admin123)"
echo "2. Make more requests: curl http://localhost:9080/api/users"
echo "3. Watch logs: docker logs -f haproxy-mirror"
echo ""
echo "To stop everything:"
echo "  cd standalone-haproxy && docker compose down"
echo "  cd .. && docker compose down"
echo ""

