const express = require('express');
const morgan = require('morgan');

const app = express();
const PORT = process.env.PORT || 8081;

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(morgan('combined'));

// Custom logging middleware
app.use((req, res, next) => {
  console.log('\n🔄 ========== MIRROR/TEST SERVER ==========');
  console.log(`[${new Date().toISOString()}] ${req.method} ${req.path}`);
  console.log('Headers:', JSON.stringify(req.headers, null, 2));
  if (Object.keys(req.body).length > 0) {
    console.log('Body:', JSON.stringify(req.body, null, 2));
  }
  console.log('============================================\n');
  next();
});

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    server: 'test/mirror',
    timestamp: new Date().toISOString()
  });
});

// Sample API endpoints (matching production)
app.get('/api/users', (req, res) => {
  console.log('[MIRRORED TRAFFIC] GET /api/users - Fetching all users');
  console.log('Query params:', req.query);
  console.log(' Sending response with 2 users');
  
  res.json({
    server: 'test/mirror',
    data: [
      { id: 1, name: 'John Doe', email: 'john@example.com' },
      { id: 2, name: 'Jane Smith', email: 'jane@example.com' }
    ]
  });
});

app.get('/api/users/:id', (req, res) => {
  const userId = req.params.id;
  res.json({
    server: 'test/mirror',
    data: { id: userId, name: 'User ' + userId, email: `user${userId}@example.com` }
  });
});

app.post('/api/users', (req, res) => {
  console.log('🔄 [MIRRORED] Creating user with data:', req.body);
  res.status(201).json({
    server: 'test/mirror',
    message: 'User created (mirrored)',
    data: {
      id: Math.floor(Math.random() * 1000),
      ...req.body
    }
  });
});

app.put('/api/users/:id', (req, res) => {
  const userId = req.params.id;
  console.log(`🔄 [MIRRORED] Updating user ${userId} with data:`, req.body);
  res.json({
    server: 'test/mirror',
    message: 'User updated (mirrored)',
    data: {
      id: userId,
      ...req.body
    }
  });
});

app.delete('/api/users/:id', (req, res) => {
  const userId = req.params.id;
  console.log(`🔄 [MIRRORED] Deleting user ${userId}`);
  res.json({
    server: 'test/mirror',
    message: 'User deleted (mirrored)',
    userId: userId
  });
});

// Catch all route
app.all('*', (req, res) => {
  res.status(404).json({
    server: 'test/mirror',
    error: 'Route not found',
    method: req.method,
    path: req.path
  });
});

app.listen(PORT, () => {
  console.log(`🔄 Test/Mirror server running on port ${PORT}`);
});

