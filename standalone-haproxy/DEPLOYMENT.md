# Deployment Scenarios for Standalone HAProxy

## Scenario 1: Insert HAProxy Between Nginx and Application

### Current Architecture
```
┌─────────┐          ┌─────────────────┐
│  Nginx  │─────────▶│   Application   │
│  :80    │          │   :8080         │
└─────────┘          └─────────────────┘
```

### New Architecture with HAProxy
```
┌─────────┐     ┌──────────┐     ┌─────────────────┐
│  Nginx  │────▶│ HAProxy  │────▶│   Application   │
│  :80    │     │  :8080   │     │   :3000         │
└─────────┘     └──────────┘     └─────────────────┘
                      │
                      │ mirror
                      ▼
                ┌──────────────┐
                │ Test Server  │
                │   :8081      │
                └──────────────┘
```

### Deployment Steps

**1. Move Application to Different Port**

Update your application to listen on port 3000 (or any other port).

**2. Configure HAProxy**

Create `.env`:
```bash
PROD_SERVER_HOST=host.docker.internal
PROD_SERVER_PORT=3000
MIRROR_SERVER_URL=http://test-server.example.com:8081
HAPROXY_PORT=8080
```

**3. Deploy HAProxy**

```bash
docker compose up -d
```

**4. Update Nginx Configuration**

Before:
```nginx
upstream app_backend {
    server localhost:8080;
}
```

After:
```nginx
upstream haproxy_backend {
    server localhost:8080;  # HAProxy
}

server {
    listen 80;
    location / {
        proxy_pass http://haproxy_backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

**5. Test & Reload**

```bash
sudo nginx -t
sudo nginx -s reload
```

---

## Scenario 2: Multiple Backend Servers

### Architecture
```
                    ┌─────────────────┐
                 ┌─▶│ Production App 1│
                 │  └─────────────────┘
┌──────────┐     │  ┌─────────────────┐
│ HAProxy  │────┼─▶│ Production App 2│
└──────────┘     │  └─────────────────┘
      │          │  ┌─────────────────┐
      │          └─▶│ Production App 3│
      │             └─────────────────┘
      │
      └──mirror──▶ Test Server
```

### Configuration

Edit `haproxy-template.cfg`:

```cfg
backend be_production_app
    mode http
    balance roundrobin
    option httpchk GET /health
    
    server prod1 PROD_SERVER_HOST_1:PROD_SERVER_PORT_1 check
    server prod2 PROD_SERVER_HOST_2:PROD_SERVER_PORT_2 check
    server prod3 PROD_SERVER_HOST_3:PROD_SERVER_PORT_3 check
```

Update startup script to handle multiple servers.

---

## Scenario 3: Cloud Deployment (AWS/GCP/Azure)

### Architecture
```
┌─────────────────────────────────────────┐
│            Load Balancer                 │
│         (AWS ALB / GCP LB)              │
└──────────────────┬──────────────────────┘
                   │
                   ▼
         ┌──────────────────┐
         │  HAProxy EC2     │
         │  Container       │
         └────────┬─────────┘
                  │
         ┌────────┴─────────┐
         ▼                  ▼
    ┌─────────┐      ┌──────────┐
    │ Prod ASG│      │Test Env  │
    └─────────┘      └──────────┘
```

### Deployment Steps

**1. Create EC2 Instance / VM**

```bash
# SSH into your server
ssh user@your-server.com

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
```

**2. Clone and Configure**

```bash
cd /opt
git clone <your-repo>
cd standalone-haproxy

# Create production config
cat > .env << EOF
PROD_SERVER_HOST=10.0.1.100
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://test-server.internal:8081
HAPROXY_PORT=8080
STATS_PORT=8404
EOF
```

**3. Set Up as System Service**

Create `/etc/systemd/system/haproxy-mirror.service`:

```ini
[Unit]
Description=HAProxy Traffic Mirror
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/opt/standalone-haproxy
ExecStart=/usr/bin/docker compose up -d
ExecStop=/usr/bin/docker compose down
TimeoutStartSec=0

[Install]
WantedBy=multi-user.target
```

Enable and start:
```bash
sudo systemctl enable haproxy-mirror
sudo systemctl start haproxy-mirror
sudo systemctl status haproxy-mirror
```

**4. Configure Load Balancer**

Point your ALB/Load Balancer target group to:
- Instance: HAProxy EC2
- Port: 8080
- Health check: `/health`

---

## Scenario 4: Kubernetes Deployment

### Architecture
```
    Ingress
       ↓
   HAProxy Pod
       ↓
   Production Service ──▶ Production Pods
       ↓ (mirror)
   Test Service ──▶ Test Pods
```

### Deployment

**haproxy-deployment.yaml**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: haproxy-mirror
spec:
  replicas: 2
  selector:
    matchLabels:
      app: haproxy-mirror
  template:
    metadata:
      labels:
        app: haproxy-mirror
    spec:
      containers:
      - name: haproxy
        image: your-registry/haproxy-mirror:latest
        env:
        - name: PROD_SERVER_HOST
          value: "production-service.default.svc.cluster.local"
        - name: PROD_SERVER_PORT
          value: "8080"
        - name: MIRROR_SERVER_URL
          value: "http://test-service.default.svc.cluster.local:8081"
        ports:
        - containerPort: 8080
        - containerPort: 8404
---
apiVersion: v1
kind: Service
metadata:
  name: haproxy-mirror-service
spec:
  selector:
    app: haproxy-mirror
  ports:
  - name: http
    port: 8080
    targetPort: 8080
  - name: stats
    port: 8404
    targetPort: 8404
  type: LoadBalancer
```

Deploy:
```bash
kubectl apply -f haproxy-deployment.yaml
```

---

## Scenario 5: Docker Swarm

### Stack File

**docker-stack.yml**

```yaml
version: '3.8'

services:
  haproxy:
    image: your-registry/haproxy-mirror:latest
    environment:
      PROD_SERVER_HOST: production-service
      PROD_SERVER_PORT: 8080
      MIRROR_SERVER_URL: http://test-service:8081
    ports:
      - "8080:8080"
      - "8404:8404"
    networks:
      - app-network
    deploy:
      replicas: 3
      update_config:
        parallelism: 1
        delay: 10s
      restart_policy:
        condition: on-failure

networks:
  app-network:
    external: true
```

Deploy:
```bash
docker stack deploy -c docker-stack.yml haproxy-mirror
```

---

## Scenario 6: Behind Existing Load Balancer

### Architecture
```
┌──────────────────┐
│ Existing LB      │
│ (F5/AWS ALB/etc) │
└────────┬─────────┘
         │
         ▼
┌──────────────────┐
│ HAProxy Layer    │
│ (Traffic Mirror) │
└────────┬─────────┘
         │
    ┌────┴─────┐
    ▼          ▼
┌──────┐  ┌────────┐
│ Prod │  │  Test  │
└──────┘  └────────┘
```

### Configuration

1. Deploy HAProxy on internal network
2. Configure existing LB to forward to HAProxy
3. HAProxy forwards to production + mirrors to test

```bash
# .env configuration
PROD_SERVER_HOST=internal-prod-lb.local
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://test-env.local:8081
HAPROXY_PORT=8080
```

---

## Scenario 7: Blue-Green Deployment Testing

Use traffic mirroring to test "green" environment before switching.

### Architecture
```
┌──────────┐
│ HAProxy  │
└────┬─────┘
     │
     ├──▶ Blue (current production)
     │
     └──▶ Green (new version) - MIRROR ONLY
```

When ready to switch:
```bash
# Update .env to make Green the primary
PROD_SERVER_HOST=green-server.local
MIRROR_SERVER_URL=http://blue-server.local:8080
```

---

## Scenario 8: API Version Testing

Test new API version with real traffic.

```
┌──────────┐
│ HAProxy  │
└────┬─────┘
     │
     ├──▶ API v1 (production) ─▶ Response to client
     │
     └──▶ API v2 (test) ───────▶ No response (mirror)
```

Configuration:
```bash
PROD_SERVER_HOST=api-v1.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://api-v2.internal:8080
```

---

## Common Configuration Patterns

### Pattern 1: Same Host, Different Ports

```bash
PROD_SERVER_HOST=localhost
PROD_SERVER_PORT=3000
MIRROR_SERVER_URL=http://localhost:3001
```

### Pattern 2: Different Hosts, Same Port

```bash
PROD_SERVER_HOST=prod.internal
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://test.internal:8080
```

### Pattern 3: Via DNS

```bash
PROD_SERVER_HOST=prod-api.company.com
PROD_SERVER_PORT=80
MIRROR_SERVER_URL=http://test-api.company.com:80
```

### Pattern 4: Direct IP

```bash
PROD_SERVER_HOST=10.0.1.100
PROD_SERVER_PORT=8080
MIRROR_SERVER_URL=http://10.0.2.100:8080
```

---

## Monitoring Best Practices

### 1. Stats Page

Always expose stats page on internal network:
```
http://haproxy-host:8404/stats
```

### 2. Prometheus Metrics

Add to HAProxy config:
```cfg
frontend prometheus
    bind *:9090
    http-request use-service prometheus-exporter if { path /metrics }
```

### 3. Logging

Forward logs to centralized logging:
```bash
docker run -d \
  --log-driver=syslog \
  --log-opt syslog-address=udp://logserver:514 \
  ...
```

---

## Security Considerations

### 1. Network Isolation

Deploy HAProxy in private subnet, only expose through LB.

### 2. Authentication

Protect stats page:
```cfg
stats auth admin:strong-password
```

### 3. Rate Limiting

Add to HAProxy config:
```cfg
frontend fe_main
    stick-table type ip size 100k expire 30s store http_req_rate(10s)
    http-request track-sc0 src
    http-request deny deny_status 429 if { sc_http_req_rate(0) gt 100 }
```

### 4. SSL/TLS

Terminate SSL at HAProxy:
```cfg
frontend fe_main
    bind *:443 ssl crt /etc/ssl/certs/server.pem
```

---

## Rollback Plan

If issues occur:

1. **Quick Fix**: Point Nginx directly to application
   ```nginx
   proxy_pass http://localhost:3000;  # Bypass HAProxy
   ```

2. **Stop HAProxy**:
   ```bash
   docker compose down
   ```

3. **Revert Nginx config**:
   ```bash
   sudo nginx -s reload
   ```

---

## Performance Tuning

### For High Traffic

1. Increase maxconn:
   ```cfg
   defaults
       maxconn 10000
   ```

2. Use multiple workers:
   ```cfg
   global
       nbthread 4
   ```

3. Tune timeouts:
   ```cfg
   defaults
       timeout connect 3s
       timeout client  30s
       timeout server  30s
   ```

### For Low Latency

1. Minimize health check interval
2. Use keep-alive connections
3. Enable HTTP/2

---

## Next Steps

1. Choose your deployment scenario
2. Follow the specific guide
3. Test thoroughly before production
4. Set up monitoring and alerts
5. Document your configuration

