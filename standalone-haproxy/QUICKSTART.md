# 🚀 Standalone HAProxy - Quick Start

Deploy HAProxy traffic mirroring in 3 steps.

## Prerequisites

- Docker and Docker Compose installed
- Your production application running
- Your test/mirror application running

## Step 1: Configure

Create `.env` file:

```bash
cat > .env << 'EOF'
# Production server (your existing app)
PROD_SERVER_HOST=192.168.1.100
PROD_SERVER_PORT=8080

# Test/Mirror server
MIRROR_SERVER_URL=http://192.168.1.101:8081

# HAProxy ports
HAPROXY_PORT=8080
STATS_PORT=8404
EOF
```

**Replace the IP addresses** with your actual server IPs!

### For Local Testing

If your apps run on the same machine as Docker:

```bash
cat > .env << 'EOF'
PROD_SERVER_HOST=host.docker.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://host.docker.internal:8081
HAPROXY_PORT=8080
STATS_PORT=8404
EOF
```

## Step 2: Deploy

```bash
docker compose up --build -d
```

Check status:
```bash
docker ps
docker logs haproxy-mirror
```

## Step 3: Route Traffic Through HAProxy

### Option A: Update Nginx

Edit your Nginx config:

```nginx
upstream haproxy {
    server localhost:8080;
}

server {
    listen 80;
    location / {
        proxy_pass http://haproxy;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

Reload:
```bash
sudo nginx -t && sudo nginx -s reload
```

### Option B: Direct Test

```bash
curl http://localhost:8080/api/endpoint
```

## Verify It's Working

**1. Check HAProxy Stats:**
```
http://localhost:8404/stats
```
Login: `admin` / `admin123`

**2. Check Logs:**
```bash
# HAProxy logs
docker logs -f haproxy-mirror

# Your production app logs
# (should see requests coming in)

# Your test server logs
# (should see MIRRORED requests)
```

**3. Make Test Request:**
```bash
curl http://localhost:8080/your-api-endpoint
```

You should see:
- ✅ Production app receives and responds
- ✅ Test server receives mirrored traffic
- ✅ Client gets production response only

## 🎉 Done!

Your traffic is now being mirrored!

## Common Issues

### Can't connect to production server

```bash
# Test connectivity from HAProxy container
docker exec haproxy-mirror curl http://PROD_SERVER_HOST:PROD_SERVER_PORT/health

# For local services, use host.docker.internal instead of localhost
```

### Port 8080 already in use

```bash
# Change in .env file
HAPROXY_PORT=8081

# Restart
docker compose down && docker compose up -d
```

### Mirror not working

```bash
# Check spoa-mirror is running
docker exec haproxy-mirror ps aux | grep spoa

# Check mirror URL is accessible
docker exec haproxy-mirror curl MIRROR_SERVER_URL/health
```

## Next Steps

- Monitor stats at `http://localhost:8404/stats`
- Check both production and test server logs
- Tune configuration in `haproxy-template.cfg`
- Set up proper monitoring/alerting

For detailed documentation, see [README.md](./README.md)

