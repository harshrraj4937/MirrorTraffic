# 🚀 Quick Start Guide

## Start the System

```bash
cd /home/harshrraj4937/Desktop/test/mirror-traffic
docker-compose up --build
```

Wait for all services to start (you'll see logs from all three containers).

## Test Traffic Mirroring

### Option 1: Use the Test Script (Recommended)

Open a new terminal and run:

```bash
cd /home/harshrraj4937/Desktop/test/mirror-traffic
./test-requests.sh
```

### Option 2: Manual Testing

```bash
# Simple GET request
curl http://localhost/api/users

# POST with data
curl -X POST http://localhost/api/users \
  -H "Content-Type: application/json" \
  -d '{"name": "John Doe", "email": "john@example.com"}'
```

## Watch the Magic Happen! 🎩✨

Open **3 separate terminals** to see traffic mirroring in action:

**Terminal 1 - Production Server Logs:**
```bash
docker logs -f production-server
```

**Terminal 2 - Test/Mirror Server Logs:**
```bash
docker logs -f test-server
```

**Terminal 3 - HAProxy Logs:**
```bash
docker logs -f haproxy
```

Now make a request:
```bash
curl http://localhost/api/users
```

### What You'll See:

✅ **Production Server** receives and processes the request  
✅ **Test Server** receives the SAME mirrored request  
✅ **Only Production Server's response** is sent back to the client  
✅ **Zero added latency** for the client  

## Check HAProxy Stats

Open in browser: http://localhost:8404/stats

## Stop Everything

```bash
docker-compose down
```

## Tips

- All requests to `http://localhost` go through HAProxy
- Direct access to servers:
  - Production: `http://localhost:8080`
  - Test: `http://localhost:8081`
- Mirroring is "fire and forget" - no impact on client response time
- Currently mirroring 100% of traffic (configurable)

## Common Issues

**Port already in use?**
```bash
# Check what's using port 80
sudo lsof -i :80
# Or change the port in docker-compose.yml
```

**Can't see mirrored requests?**
```bash
# Check if spoa-mirror is running
docker exec haproxy ps aux | grep spoa-mirror

# Restart everything
docker-compose down && docker-compose up --build
```

