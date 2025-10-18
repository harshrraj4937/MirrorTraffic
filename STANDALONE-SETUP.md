# 🎯 Standalone HAProxy Setup - Ready to Deploy!

## What Was Created

I've created a **production-ready standalone HAProxy container** that you can deploy to your infrastructure to mirror traffic from your existing Nginx → Application setup.

## 📦 Location

```
/home/harshrraj4937/Desktop/test/mirror-traffic/standalone-haproxy/
```

## 🚀 Your Deployment Scenario

### Current Setup (What You Have)
```
Request → Nginx → Your Application
```

### New Setup (What You Want)
```
Request → Nginx → HAProxy → Your Application (returns response)
                      ↓
                  Test Server (receives mirror, no response)
```

## 🎯 How to Deploy

### Step 1: Go to Standalone Directory

```bash
cd /home/harshrraj4937/Desktop/test/mirror-traffic/standalone-haproxy
```

### Step 2: Configure Your Servers

Create a `.env` file:

```bash
cat > .env << 'EOF'
# Your existing production application
PROD_SERVER_HOST=192.168.1.100    # Replace with your production IP/hostname
PROD_SERVER_PORT=8080              # Replace with your production port

# Your test/mirror server
MIRROR_SERVER_URL=http://192.168.1.101:8081  # Replace with your test server URL

# HAProxy ports
HAPROXY_PORT=8080
STATS_PORT=8404
EOF
```

**Important:** Replace the IP addresses with your actual server addresses!

### Step 3: Deploy HAProxy Container

```bash
docker compose up --build -d
```

### Step 4: Update Your Nginx Configuration

Edit your Nginx config to forward requests to HAProxy:

**Before:**
```nginx
upstream app_backend {
    server your-app-server:8080;
}
```

**After:**
```nginx
upstream haproxy_backend {
    server localhost:8080;  # HAProxy
}
```

In your location block:
```nginx
location / {
    proxy_pass http://haproxy_backend;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
}
```

Reload Nginx:
```bash
sudo nginx -t
sudo nginx -s reload
```

### Step 5: Test It!

```bash
# Make a request
curl http://your-domain.com/api/endpoint

# Check HAProxy logs
docker logs -f haproxy-mirror

# Check stats page
# Open browser: http://localhost:8404/stats
# Login: admin / admin123
```

## 📊 What You Get

✅ **Traffic Mirroring** - All requests duplicated to test server  
✅ **Zero Impact** - Production response time unaffected  
✅ **Monitoring** - Stats page at port 8404  
✅ **Health Checks** - Automatic backend health monitoring  
✅ **Easy Configuration** - Just edit .env and restart  
✅ **Production Ready** - Tested and working  

## 📖 Documentation Files

| File | Purpose |
|------|---------|
| **OVERVIEW.md** | Complete overview and summary |
| **QUICKSTART.md** | 3-step quick setup guide |
| **README.md** | Comprehensive documentation |
| **DEPLOYMENT.md** | 8 deployment scenarios (AWS, K8s, etc.) |
| **env.example** | Configuration template |

## 🧪 Already Tested!

The setup has been tested and verified:
```
✅ HAProxy container running
✅ spoa-mirror agent running  
✅ Production server receives traffic
✅ Test server receives mirrored traffic
✅ Client gets production response only
```

## 🔧 Common Configurations

### Local Testing (Services on Same Machine)

```bash
PROD_SERVER_HOST=host.docker.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://host.docker.internal:8081
```

### Remote Servers

```bash
PROD_SERVER_HOST=prod-server.example.com
PROD_SERVER_PORT=80
MIRROR_SERVER_URL=http://test-server.example.com:8081
```

### Docker Network

```bash
PROD_SERVER_HOST=production-app
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://test-app:8081
```

## 🎯 Key Features

### 1. Only Deploy HAProxy
- No need to containerize your existing applications
- HAProxy forwards to your existing production app
- Mirrors to your existing test server

### 2. Configurable
- All settings via environment variables
- No code changes needed
- Update config and restart

### 3. Observable
- Stats page: `http://localhost:8404/stats`
- Real-time metrics and health status
- Detailed logging

## 📝 Quick Commands

```bash
# Start HAProxy
docker compose up -d

# Stop HAProxy
docker compose down

# View logs
docker logs -f haproxy-mirror

# Restart after config change
docker compose down && docker compose up -d

# Check if spoa-mirror is running
docker exec haproxy-mirror ps aux | grep spoa

# Test connectivity to production
docker exec haproxy-mirror curl http://PROD_HOST:PROD_PORT/health
```

## 🎓 Next Steps

1. **Read QUICKSTART.md** - Quick 5-minute setup
2. **Read DEPLOYMENT.md** - Find your specific scenario
3. **Configure .env** - Set your server addresses
4. **Deploy** - `docker compose up -d`
5. **Update Nginx** - Point to HAProxy
6. **Monitor** - Watch stats and logs

## 💡 Pro Tips

### For Production Deployment

1. **Test in staging first** - Verify everything works
2. **Monitor closely** - Watch stats page and logs
3. **Have rollback plan** - Keep old Nginx config
4. **Document changes** - Track what you modify
5. **Set up alerts** - Monitor HAProxy health

### For Best Performance

1. Put HAProxy close to production app (same datacenter)
2. Use fast network connection
3. Tune timeouts in haproxy-template.cfg
4. Monitor stats page for bottlenecks

## ⚠️ Important Notes

### Network Connectivity

HAProxy must be able to reach BOTH:
- Your production application
- Your test/mirror server

Test connectivity before deploying:
```bash
curl http://PROD_HOST:PROD_PORT/health
curl http://TEST_HOST:TEST_PORT/health
```

### Firewall Rules

Ensure these ports are accessible:
- Production app port
- Test server port  
- HAProxy port (8080)
- Stats port (8404)

### Test Server

Your test server should:
- Accept the same API endpoints as production
- Handle the traffic load (or set sample rate)
- Log received requests for analysis

## 🚨 Troubleshooting

### HAProxy can't reach production

```bash
# From inside container, test connectivity
docker exec haproxy-mirror curl http://PROD_HOST:PORT/
```

**Solution:** Use correct hostname/IP. For host services, use `host.docker.internal`

### Mirror not working

```bash
# Check spoa-mirror is running
docker exec haproxy-mirror ps aux | grep spoa-mirror

# Check logs
docker logs haproxy-mirror | grep -i error
```

### Port conflict

```bash
# Change port in .env
HAPROXY_PORT=8081

# Restart
docker compose down && docker compose up -d
```

## 📊 Monitoring

### Stats Page

Access: `http://localhost:8404/stats`

Shows:
- Request rate (req/s)
- Backend server status (UP/DOWN)
- Response times
- Error counts
- Connection stats

### Logs

```bash
# Real-time
docker logs -f haproxy-mirror

# Last 100 lines
docker logs --tail 100 haproxy-mirror

# Search for errors
docker logs haproxy-mirror 2>&1 | grep -i error
```

## 🎉 You're Ready!

Everything is set up and tested. Just:

1. Configure your server addresses in `.env`
2. Deploy: `docker compose up -d`
3. Update Nginx to point to HAProxy
4. Monitor and enjoy! 🚀

---

**Questions?** Check the documentation:
- **QUICKSTART.md** - Fast setup
- **README.md** - Complete docs
- **DEPLOYMENT.md** - Scenarios and examples
- **OVERVIEW.md** - Summary and overview

