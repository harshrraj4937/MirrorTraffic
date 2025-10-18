# Standalone HAProxy Traffic Mirror

Deploy HAProxy as a standalone container to mirror traffic from your existing application to a test environment.

## 🎯 Architecture

```
┌─────────┐        ┌──────────┐        ┌────────────────────┐
│  Nginx  │───────▶│ HAProxy  │───────▶│ Your Production    │
│         │        │ :8080    │        │ Application        │
└─────────┘        └──────────┘        └────────────────────┘
                        │
                        │ (mirror)
                        ▼
                   ┌──────────────┐
                   │ Test Server  │
                   │ (mirrored)   │
                   └──────────────┘
```

**Traffic Flow:**
1. Your Nginx sends requests to HAProxy (port 8080)
2. HAProxy forwards to your production application
3. HAProxy simultaneously mirrors traffic to test server
4. Client receives response only from production

## 🚀 Quick Start

### 1. Configure Your Servers

Copy the example configuration:
```bash
cp env.example .env
```

Edit `.env` with your server details:
```bash
# Your production application
PROD_SERVER_HOST=192.168.1.100
PROD_SERVER_PORT=8080

# Your test/mirror server
MIRROR_SERVER_URL=http://192.168.1.101:8081

# HAProxy will listen on this port
HAPROXY_PORT=8080
```

### 2. Build and Start HAProxy

```bash
docker compose up --build -d
```

### 3. Configure Your Nginx

Update your Nginx configuration to forward to HAProxy:

```nginx
upstream haproxy_backend {
    server localhost:8080;  # HAProxy container
}

server {
    listen 80;
    server_name example.com;
    
    location / {
        proxy_pass http://haproxy_backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Reload Nginx:
```bash
sudo nginx -t && sudo nginx -s reload
```

### 4. Test Traffic Mirroring

Make a request through Nginx:
```bash
curl http://your-domain.com/api/endpoint
```

Check HAProxy logs:
```bash
docker logs -f haproxy-mirror
```

## 📊 Monitoring

### HAProxy Stats Page

Access the stats page at: **http://localhost:8404/stats**

- Username: `admin`
- Password: `admin123`

View real-time metrics:
- Request rates
- Backend server health
- Response times
- Error rates

### Docker Logs

```bash
# Follow logs
docker logs -f haproxy-mirror

# Last 100 lines
docker logs --tail 100 haproxy-mirror
```

## 🔧 Configuration Options

### Environment Variables

| Variable | Description | Default | Example |
|----------|-------------|---------|---------|
| `PROD_SERVER_HOST` | Production server hostname/IP | `host.docker.internal` | `192.168.1.100` |
| `PROD_SERVER_PORT` | Production server port | `8080` | `8080` |
| `MIRROR_SERVER_URL` | Full URL of mirror/test server | `http://host.docker.internal:8081` | `http://test.example.com:8081` |
| `HAPROXY_PORT` | HAProxy listening port | `8080` | `8080` |
| `STATS_PORT` | Stats page port | `8404` | `8404` |

### Common Scenarios

#### Scenario 1: Services on Host Machine

```bash
PROD_SERVER_HOST=host.docker.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://host.docker.internal:8081
```

#### Scenario 2: Services on Remote Servers

```bash
PROD_SERVER_HOST=prod-server.example.com
PROD_SERVER_PORT=80
MIRROR_SERVER_URL=http://test-server.example.com:8081
```

#### Scenario 3: Services in Docker Network

```bash
PROD_SERVER_HOST=production-app
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://test-app:8081
```

Then add to docker-compose.yml:
```yaml
networks:
  - your-app-network
  
networks:
  your-app-network:
    external: true
```

## 🔄 Deployment Workflows

### Deploy to Existing Infrastructure

1. **Update your load balancer/Nginx** to point to HAProxy
2. **Deploy HAProxy container** on your infrastructure
3. **Configure backend servers** via environment variables
4. **Monitor** traffic flow through stats page

### Example: Insert HAProxy Between Nginx and App

**Before:**
```
Nginx ──▶ Application
```

**After:**
```
Nginx ──▶ HAProxy ──▶ Application
                │
                └──▶ Test Server (mirror)
```

**Steps:**
1. Deploy HAProxy: `docker compose up -d`
2. Update Nginx upstream: `proxy_pass http://localhost:8080;`
3. Test: `curl http://your-domain.com`
4. Verify test server receives mirrored traffic

## 🛠️ Management Commands

### Start HAProxy

```bash
docker compose up -d
```

### Stop HAProxy

```bash
docker compose down
```

### Restart HAProxy

```bash
docker compose restart
```

### Update Configuration

1. Edit `.env` file
2. Restart: `docker compose down && docker compose up -d`

### View Real-time Logs

```bash
docker logs -f haproxy-mirror
```

### Check HAProxy Status

```bash
docker exec haproxy-mirror ps aux | grep haproxy
docker exec haproxy-mirror ps aux | grep spoa-mirror
```

## 🔍 Troubleshooting

### HAProxy Can't Connect to Production Server

**Problem:** Backend server unreachable

**Solutions:**

1. **Check network connectivity:**
   ```bash
   docker exec haproxy-mirror curl http://PROD_SERVER_HOST:PROD_SERVER_PORT/health
   ```

2. **For host machine services:**
   - Use `host.docker.internal` instead of `localhost`
   - Ensure service is listening on `0.0.0.0`, not `127.0.0.1`

3. **Check firewall rules:**
   ```bash
   sudo ufw status
   sudo iptables -L
   ```

### Mirror Server Not Receiving Traffic

**Check spoa-mirror is running:**
```bash
docker exec haproxy-mirror ps aux | grep spoa-mirror
```

**Check spoa-mirror logs:**
```bash
docker logs haproxy-mirror 2>&1 | grep spoa
```

**Verify mirror URL is accessible:**
```bash
docker exec haproxy-mirror curl MIRROR_SERVER_URL/health
```

### Port Already in Use

```bash
# Check what's using port 8080
sudo lsof -i :8080

# Change port in .env
HAPROXY_PORT=8081
```

### Can't Access Stats Page

1. Verify stats port is exposed: `docker ps`
2. Try: `http://localhost:8404/stats`
3. Credentials: `admin` / `admin123`

## 📈 Production Considerations

### Health Checks

HAProxy checks backend health every 10 seconds:
- After 3 failed checks, server marked DOWN
- After 2 successful checks, server marked UP

### Performance Tuning

Edit `haproxy-template.cfg`:

```cfg
defaults
    timeout connect 5000    # Adjust for your network
    timeout client  50000   # Adjust for long-running requests
    timeout server  50000   # Adjust for slow backends
    maxconn 4096           # Adjust for expected load
```

### Security

1. **Change stats credentials:**
   Edit `haproxy-template.cfg`:
   ```cfg
   stats auth admin:your-secure-password
   ```

2. **Restrict stats access:**
   ```cfg
   stats auth admin:password
   stats http-request allow if { src 10.0.0.0/8 }
   stats http-request deny
   ```

3. **Use HTTPS:**
   Add SSL certificate configuration to HAProxy

### Scaling

For high traffic:
1. Increase `maxconn` in haproxy.cfg
2. Add more worker processes
3. Deploy multiple HAProxy instances behind a load balancer

## 📦 Docker Network Options

### Option 1: Host Network (Simplest)

```yaml
services:
  haproxy:
    network_mode: "host"
```

Use `localhost` for services on the same machine.

### Option 2: Bridge Network (Default)

Use `host.docker.internal` to access host services.

### Option 3: Custom Network

```yaml
networks:
  - app-network
  
networks:
  app-network:
    external: true
```

Use container names or service names as hostnames.

## 🔐 Environment-Specific Configs

### Development

```bash
PROD_SERVER_HOST=host.docker.internal
PROD_SERVER_PORT=3000
MIRROR_SERVER_URL=http://host.docker.internal:3001
```

### Staging

```bash
PROD_SERVER_HOST=staging-app.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://staging-test.internal:8081
```

### Production

```bash
PROD_SERVER_HOST=prod-app.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://test-env.internal:8081
```

## 📝 Files Overview

```
standalone-haproxy/
├── Dockerfile                 # HAProxy + spoa-mirror image
├── docker-compose.yml         # Deployment configuration
├── haproxy-template.cfg       # HAProxy config template
├── mirror.conf               # SPOE mirror configuration
├── start-haproxy.sh          # Startup script
├── env.example               # Configuration example
└── README.md                 # This file
```

## 🎯 Use Cases

### 1. Gradual Rollout
Mirror production traffic to new version before switching over.

### 2. Performance Testing
See how new code performs with real traffic patterns.

### 3. Bug Detection
Find race conditions and edge cases in test environment.

### 4. Database Migration Testing
Test new database schema with real query patterns.

### 5. API Version Testing
Test API v2 with v1 traffic before deprecating v1.

## 📞 Support

For issues or questions:
1. Check HAProxy stats: `http://localhost:8404/stats`
2. View logs: `docker logs haproxy-mirror`
3. Verify connectivity: `docker exec haproxy-mirror curl <backend-url>`

## 📚 References

- [HAProxy Documentation](http://www.haproxy.org/)
- [HAProxy Traffic Mirroring Blog](https://www.haproxy.com/blog/haproxy-traffic-mirroring-for-real-world-testing)
- [SPOE Documentation](https://www.haproxy.org/download/2.0/doc/SPOE.txt)
- [spoa-mirror GitHub](https://github.com/haproxytech/spoa-mirror)

