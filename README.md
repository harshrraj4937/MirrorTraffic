# HAProxy Traffic Mirroring Test Setup

This project demonstrates HAProxy traffic mirroring (shadowing) using two Node.js Express servers and the HAProxy SPOE (Stream Processing Offload Engine).

## 📋 Overview

- **Production Server**: Runs on port 8080, handles actual client requests
- **Test/Mirror Server**: Runs on port 8081, receives mirrored traffic
- **HAProxy**: Runs on port 80, mirrors traffic from production to test server
- **HAProxy Stats**: Available on port 8404

## 🏗️ Architecture

```
Client Request (port 80)
        ↓
    HAProxy
        ↓
        ├─→ Production Server (port 8080) ──→ Response to Client
        └─→ SPOE Mirror Agent ──→ Test Server (port 8081) (no response)
```

## 🚀 Quick Start

### Prerequisites

- Docker and Docker Compose installed
- curl and jq (for testing)

### 1. Build and Start All Services

```bash
docker-compose up --build
```

This will start:
- Production API server on http://localhost:8080
- Test/Mirror API server on http://localhost:8081
- HAProxy on http://localhost:80
- HAProxy Stats on http://localhost:8404/stats

### 2. Test the Setup

In a new terminal, run the test script:

```bash
chmod +x test-requests.sh
./test-requests.sh
```

### 3. Verify Traffic Mirroring

Open separate terminals to watch the logs:

**Terminal 1 - Production Server:**
```bash
docker logs -f production-server
```

**Terminal 2 - Test/Mirror Server:**
```bash
docker logs -f test-server
```

**Terminal 3 - HAProxy:**
```bash
docker logs -f haproxy
```

Now make a request and you'll see both servers receive it:

```bash
curl http://localhost/api/users
```

You should see:
- ✅ Production server logs the request
- ✅ Test server logs the mirrored request
- ✅ Only production server's response is returned to the client

## 📝 API Endpoints

### Available Routes

- `GET /health` - Health check
- `GET /api/users` - List all users
- `GET /api/users/:id` - Get user by ID
- `POST /api/users` - Create a new user
- `PUT /api/users/:id` - Update user
- `DELETE /api/users/:id` - Delete user

### Example Requests

**GET Request:**
```bash
curl http://localhost/api/users
```

**POST Request:**
```bash
curl -X POST http://localhost/api/users \
  -H "Content-Type: application/json" \
  -d '{"name": "John Doe", "email": "john@example.com"}'
```

**PUT Request:**
```bash
curl -X PUT http://localhost/api/users/123 \
  -H "Content-Type: application/json" \
  -d '{"name": "John Updated", "email": "john.updated@example.com"}'
```

**DELETE Request:**
```bash
curl -X DELETE http://localhost/api/users/123
```

## 🔧 Configuration

### HAProxy Configuration

Located in `haproxy/haproxy.cfg`:
- Frontend bound to port 80
- SPOE filter for traffic mirroring
- Backend pointing to production server

### Mirror Configuration

Located in `haproxy/mirror.conf`:
- SPOE agent configuration
- Event triggers for mirroring
- Request parameters to capture

### SPOA Mirror Agent

The spoa-mirror agent configuration:
- Port: 12345
- Mirror URL: http://test-server:8081
- Sample rate: 100% (mirror all traffic)

## 📊 Monitoring

### HAProxy Stats Page

Visit http://localhost:8404/stats to see:
- Frontend and backend statistics
- Server health status
- Request rates and response times

## 🔄 Traffic Mirroring Features

### Sample Rate Configuration

To mirror only a percentage of traffic, modify the sample rate in the spoa-mirror startup command in `scripts/start-haproxy.sh`:

```bash
/usr/local/bin/spoa-mirror \
    -p 12345 \
    -m http://test-server:8081 \
    -r 50 \    # Mirror only 50% of traffic
    -d &
```

### What Gets Mirrored

The following request data is mirrored:
- HTTP method (GET, POST, PUT, DELETE, etc.)
- URL path
- HTTP version
- Request headers
- Request body

### Fire and Forget

- Client receives response only from production server
- Test server processing doesn't affect client response time
- Mirroring happens asynchronously

## 🧪 Testing Scenarios

### 1. Basic Mirroring Test

```bash
# Send request
curl http://localhost/api/users

# Check both servers received it
docker logs production-server | tail -20
docker logs test-server | tail -20
```

### 2. POST Request with Body

```bash
curl -X POST http://localhost/api/users \
  -H "Content-Type: application/json" \
  -d '{"name": "Test User", "email": "test@example.com"}'
```

### 3. Load Testing

```bash
# Install Apache Bench (if not already installed)
sudo apt-get install apache2-utils

# Run load test
ab -n 1000 -c 10 http://localhost/api/users
```

## 🛠️ Troubleshooting

### Check if all containers are running

```bash
docker-compose ps
```

### Restart services

```bash
docker-compose down
docker-compose up --build
```

### Check spoa-mirror agent

```bash
docker exec haproxy ps aux | grep spoa-mirror
```

### View HAProxy configuration

```bash
docker exec haproxy cat /usr/local/etc/haproxy/haproxy.cfg
```

## 📦 Project Structure

```
mirror-traffic/
├── production-server/
│   ├── server.js
│   ├── package.json
│   └── Dockerfile
├── test-server/
│   ├── server.js
│   ├── package.json
│   └── Dockerfile
├── haproxy/
│   ├── haproxy.cfg
│   ├── mirror.conf
│   └── mirror-agent.cfg
├── scripts/
│   └── start-haproxy.sh
├── docker-compose.yml
├── Dockerfile.haproxy
├── test-requests.sh
└── README.md
```

## 🌐 References

- [HAProxy Traffic Mirroring Blog Post](https://www.haproxy.com/blog/haproxy-traffic-mirroring-for-real-world-testing)
- [HAProxy SPOE Documentation](https://www.haproxy.org/download/2.0/doc/SPOE.txt)
- [spoa-mirror GitHub Repository](https://github.com/haproxytech/spoa-mirror)

## 📝 Notes

- The client never waits for the mirror server's response
- Mirroring is "fire and forget" - no impact on client latency
- Perfect for testing new features with real production traffic
- Test environment doesn't need to scale to production levels (use sample rate)

## 🎯 Use Cases

1. **Feature Testing**: Test new features with real traffic before release
2. **Performance Testing**: Compare performance between versions
3. **Bug Detection**: Find race conditions and edge cases
4. **Load Testing**: See how test environment handles production patterns

## 🧹 Cleanup

Stop and remove all containers:

```bash
docker-compose down
```

Remove all images:

```bash
docker-compose down --rmi all
```

Clean up everything including volumes:

```bash
docker-compose down -v --rmi all
```

## 📄 License

This is a demonstration project for educational purposes.

