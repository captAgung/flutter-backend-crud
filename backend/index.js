require('dotenv').config();
const express = require('express');
const cors = require('cors');
const app = express();
const port = process.env.PORT || 3000;

// Middleware
app.use(express.json());
// Allow CORS from any origin (dev) and enable preflight handling
app.use(cors({ origin: true, methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'], allowedHeaders: ['Content-Type', 'Authorization'] }));
app.options('*', cors());
// Request logging for debug
app.use((req, res, next) => {
  console.log(new Date().toISOString(), req.method, req.url);
  next();
});

// Connect to DB
const db = require('./src/db');
// Setup routes
app.use('/api/auth', require('./src/routes/auth'));
app.use('/api/users', require('./src/routes/users'));
app.use('/api/products', require('./src/routes/products'));
app.use('/api/admin', require('./src/routes/admin'));

app.get('/', (req, res) => res.json({ message: 'Foodia backend is running' }));
// Health-check for quick browser/testing
app.get('/api/ping', (req, res) => res.json({ message: 'pong' }));

app.listen(port, '0.0.0.0', () => {
  console.log(`Server running on port ${port} (0.0.0.0) PID=${process.pid}`);
});

process.on('uncaughtException', (err) => {
  console.error('Uncaught exception:', err && err.stack ? err.stack : err);
});
process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled rejection at', promise, 'reason:', reason);
});
