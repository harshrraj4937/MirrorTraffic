#!/bin/bash

echo "============================================"
echo "HAProxy Traffic Mirroring Test Suite"
echo "============================================"
echo ""

BASE_URL="http://localhost"

echo "1. Health check (Production)"
curl -s "${BASE_URL}/health" | jq '.'
echo ""

echo "2. GET /api/users"
curl -s "${BASE_URL}/api/users" | jq '.'
echo ""

echo "3. GET /api/users/123"
curl -s "${BASE_URL}/api/users/123" | jq '.'
echo ""

echo "4. POST /api/users (Create user)"
curl -s -X POST "${BASE_URL}/api/users" \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice Johnson", "email": "alice@example.com"}' | jq '.'
echo ""

echo "5. PUT /api/users/123 (Update user)"
curl -s -X PUT "${BASE_URL}/api/users/123" \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice Updated", "email": "alice.updated@example.com"}' | jq '.'
echo ""

echo "6. DELETE /api/users/123"
curl -s -X DELETE "${BASE_URL}/api/users/123" | jq '.'
echo ""

echo "============================================"
echo "Test complete! Check the logs of both servers:"
echo "  docker logs production-server"
echo "  docker logs test-server"
echo "============================================"

