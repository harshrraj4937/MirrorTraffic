# Standalone HAProxy Traffic Mirror - Overview

## 📦 What You Have

A **production-ready** standalone HAProxy container that:
- ✅ Receives traffic from your Nginx/Load Balancer
- ✅ Forwards to your existing production application
- ✅ Mirrors traffic to your test server (fire-and-forget)
- ✅ **Zero impact** on production response time
- ✅ Fully configurable via environment variables
- ✅ Built-in monitoring via stats page

## 🎯 Your Use Case

```
Current Flow:
┌─────────┐          ┌─────────────────┐
│  Nginx  │─────────▶│ Your Production │
│         │          │   Application   │
└─────────┘          └─────────────────┘

New Flow with HAProxy:
┌─────────┐     ┌──────────┐     ┌─────────────────┐
│  Nginx  │────▶│ HAProxy  │────▶│ Your Production │ ──▶ Response
│         │     │ (mirror) │     │   Application   │
└─────────┘     └──────────┘     └─────────────────┘
                      │
                      │ (mirror - no response waited)
                      ▼
                ┌──────────────┐
                │ Test Server  │
                └──────────────┘
```

## 📂 Files Created

```
standalone-haproxy/
├── Dockerfile                  # HAProxy + spoa-mirror image
├── docker-compose.yml          # Easy deployment
├── haproxy-template.cfg        # HAProxy config (auto-configured)
├── mirror.conf                # SPOE mirror settings
├── start-haproxy.sh           # Startup script
├── env.example                # Configuration template
├── README.md                  # Complete documentation
├── QUICKSTART.md              # 3-step setup guide
├── DEPLOYMENT.md              # 8 deployment scenarios
├── OVERVIEW.md                # This file
└── test-with-demo-servers.sh  # Test script
```

## 🚀 Quick Start (3 Steps)

### 1. Configure

```bash
cd standalone-haproxy

cat > .env << EOF
# Your production application
PROD_SERVER_HOST=192.168.1.100
PROD_SERVER_PORT=8080

# Your test/mirror server
MIRROR_SERVER_URL=http://192.168.1.101:8081

# Ports
HAPROXY_PORT=8080
STATS_PORT=8404
EOF
```

### 2. Deploy

```bash
docker compose up -d
```

### 3. Route Traffic

Update Nginx to forward to HAProxy:

```nginx
upstream haproxy {
    server localhost:8080;
}

location / {
    proxy_pass http://haproxy;
    # ... other settings
}
```

**Done!** Traffic is now being mirrored.

## ✅ Verified & Tested

The test shows:
```
✅ HAProxy container running
✅ spoa-mirror agent running
✅ Production server receives traffic
✅ Test server receives mirrored traffic
✅ Client gets production response only
✅ Zero added latency
```

## 🔧 Configuration Examples

### For Host Machine Services

```bash
PROD_SERVER_HOST=host.docker.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://host.docker.internal:8081
```

### For Remote Servers

```bash
PROD_SERVER_HOST=prod-api.example.com
PROD_SERVER_PORT=80
MIRROR_SERVER_URL=http://test-api.example.com:8081
```

### For Docker Network

```bash
PROD_SERVER_HOST=production-app
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://test-app:8081
```

## 📊 Monitoring

### Stats Page
```
http://localhost:8404/stats
Login: admin / admin123
```

View:
- Real-time request rate
- Backend server status
- Response times
- Error counts

### Logs
```bash
# Real-time logs
docker logs -f haproxy-mirror

# Last 100 lines
docker logs --tail 100 haproxy-mirror
```

## 🎯 What Gets Mirrored

✅ HTTP Method (GET, POST, PUT, DELETE, etc.)  
✅ URL Path and Query Parameters  
✅ Request Headers  
✅ Request Body  
✅ All request metadata

❌ Response is NOT sent back to test server (fire-and-forget)

## 💡 Key Features

### 1. Fire & Forget
- Mirror server response is ignored
- No impact on client response time
- Production never waits for test server

### 2. Configurable
- Change servers via environment variables
- No code changes needed
- Restart to apply new config

### 3. Production-Ready
- Health checks on backend servers
- Automatic failover
- Connection pooling
- Load balancing support

### 4. Observable
- Built-in stats page
- Detailed logging
- Prometheus-compatible metrics

## 📖 Documentation

| File | Purpose |
|------|---------|
| **QUICKSTART.md** | Get up and running in 5 minutes |
| **README.md** | Complete reference documentation |
| **DEPLOYMENT.md** | 8 different deployment scenarios |
| **OVERVIEW.md** | This summary (you are here) |

## 🛠️ Common Tasks

### Start HAProxy
```bash
docker compose up -d
```

### Stop HAProxy
```bash
docker compose down
```

### View Logs
```bash
docker logs -f haproxy-mirror
```

### Update Configuration
```bash
# 1. Edit .env file
nano .env

# 2. Restart
docker compose down && docker compose up -d
```

### Test Connectivity
```bash
# Test production server
docker exec haproxy-mirror curl http://PROD_SERVER_HOST:PROD_SERVER_PORT/health

# Test mirror server
docker exec haproxy-mirror curl MIRROR_SERVER_URL/health
```

## 🎯 Use Cases

1. **Gradual Rollout** - Test new version with real traffic
2. **Performance Testing** - Compare old vs new version
3. **Bug Detection** - Find race conditions and edge cases
4. **API Version Testing** - Test v2 with v1 traffic
5. **Database Migration** - Test new schema with real queries
6. **Load Testing** - See how test env handles prod patterns

## ⚠️ Important Notes

### Network Access

HAProxy must be able to reach:
- ✅ Your production application
- ✅ Your test/mirror server

If they're on the same host, use: `host.docker.internal`

### Firewall Rules

Ensure ports are accessible:
- Production app port (e.g., 8080)
- Test server port (e.g., 8081)
- HAProxy port (8080)
- Stats port (8404)

### Health Checks

Your production app should have a `/health` endpoint.

If not, update `haproxy-template.cfg`:
```cfg
option httpchk GET /ping  # or your health endpoint
```

## 🔐 Security

### 1. Change Stats Password

Edit `haproxy-template.cfg`:
```cfg
stats auth admin:your-secure-password
```

### 2. Restrict Stats Access

```cfg
stats http-request allow if { src 10.0.0.0/8 }
stats http-request deny
```

### 3. Use Internal Network

Deploy HAProxy on private network, expose only through LB.

## 📈 Scaling

For high traffic:
1. Increase `maxconn` in haproxy-template.cfg
2. Deploy multiple HAProxy instances
3. Use load balancer in front of HAProxy cluster

## 🐛 Troubleshooting

### Can't connect to production

```bash
# Test from container
docker exec haproxy-mirror curl http://PROD_SERVER_HOST:PORT/health
```

### Mirror not working

```bash
# Check spoa-mirror is running
docker exec haproxy-mirror ps aux | grep spoa-mirror

# View logs
docker logs haproxy-mirror | grep spoa
```

### Port already in use

Change port in `.env`:
```bash
HAPROXY_PORT=8081
```

## 🎓 Learning Resources

- [HAProxy Documentation](http://www.haproxy.org/)
- [Traffic Mirroring Blog Post](https://www.haproxy.com/blog/haproxy-traffic-mirroring-for-real-world-testing)
- [SPOE Documentation](https://www.haproxy.org/download/2.0/doc/SPOE.txt)

## 💪 Production Checklist

Before going to production:

- [ ] Configuration tested
- [ ] Both servers reachable from HAProxy
- [ ] Stats page accessible
- [ ] Nginx/LB updated to point to HAProxy
- [ ] Monitoring set up
- [ ] Rollback plan documented
- [ ] Team trained on HAProxy stats
- [ ] Alerts configured

## 🎉 Next Steps

1. **Test in staging** - Deploy to staging first
2. **Monitor closely** - Watch stats page
3. **Compare results** - Production vs Test logs
4. **Tune configuration** - Adjust timeouts if needed
5. **Document findings** - Track what mirroring reveals
6. **Go to production** - Deploy with confidence!

## 📞 Support

Issues? Check:
1. HAProxy stats: `http://localhost:8404/stats`
2. Docker logs: `docker logs haproxy-mirror`
3. Connectivity: `docker exec haproxy-mirror curl <backend>`
4. Documentation: `README.md` and `DEPLOYMENT.md`

---

**You're all set!** 🚀 

The standalone HAProxy is ready to deploy to your infrastructure. Start with the `QUICKSTART.md` and refer to `DEPLOYMENT.md` for your specific scenario.

