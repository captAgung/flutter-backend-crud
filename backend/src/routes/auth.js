const express = require('express');
const router = express.Router();
const pool = require('../db');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const auth = require('../middleware/auth');
const { execute } = require('../db');

// utility: generate 6-digit OTP
function genOtp() {
  return ('' + Math.floor(100000 + Math.random() * 900000));
}

// register
router.post('/register', async (req, res) => {
  const { name, email, password, role } = req.body;
  if (!name || !email || !password) return res.status(400).json({ message: 'Missing fields' });
  try {
    const [rows] = await pool.execute('SELECT id FROM users WHERE email = ?', [email]);
    if (rows.length) return res.status(400).json({ message: 'Email already exists' });

    const hashed = await bcrypt.hash(password, 10);
    const userRole = role || 'customer';
    const [result] = await pool.execute('INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)', [name, email, hashed, userRole]);

    return res.json({ id: result.insertId, name, email });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// login
router.post('/login', async (req, res) => {
  console.log('POST /api/auth/login - body:', req.body);
  const { email, password } = req.body;
  if (!email || !password) return res.status(400).json({ message: 'Missing fields' });
  try {
    const [rows] = await pool.execute('SELECT id, name, email, password, role FROM users WHERE email = ?', [email]);
    const user = rows[0];
    if (!user) return res.status(400).json({ message: 'Invalid credentials' });

    const match = await bcrypt.compare(password, user.password);
    if (!match) return res.status(400).json({ message: 'Invalid credentials' });

    // ensure last_login column exists (SQLite allows adding columns at runtime)
    try {
      await execute('ALTER TABLE users ADD COLUMN last_login DATETIME');
    } catch (e) {
      // ignore if column already exists or if DB driver disallows
    }
    // update last_login timestamp
    try {
      await execute('UPDATE users SET last_login = ? WHERE id = ?', [new Date().toISOString(), user.id]);
    } catch (e) {
      console.error('Failed to update last_login:', e);
    }

    const token = jwt.sign({ id: user.id, email: user.email, role: user.role }, process.env.JWT_SECRET || 'secret_example', { expiresIn: '12h' });
    return res.json({ token, user: { id: user.id, name: user.name, email: user.email, role: user.role, last_login: new Date().toISOString() } });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// logout (persist token revocation)
router.post('/logout', auth, async (req, res) => {
  const authHeader = req.headers.authorization;
  const token = authHeader && authHeader.split(' ')[1];
  if (!token) return res.status(400).json({ message: 'No token provided' });
  try {
    await execute('INSERT OR IGNORE INTO revoked_tokens (token) VALUES (?)', [token]);
    return res.json({ message: 'Logged out' });
  } catch (err) {
    console.error('Failed to revoke token:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

module.exports = router;

// Forgot password: generate OTP and save to DB (simple demo)
router.post('/forgot', async (req, res) => {
  const { email } = req.body;
  if (!email) return res.status(400).json({ message: 'Missing email' });
  try {
    const otp = genOtp();
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString(); // 10 minutes
    await execute('INSERT INTO password_resets (email, otp, expires_at, used) VALUES (?, ?, ?, 0)', [email, otp, expiresAt]);
    // In production we would send OTP via email/SMS; here we return it for testing
    return res.json({ message: 'OTP generated', otp });
  } catch (err) {
    console.error('Failed to generate OTP:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Verify OTP
router.post('/verify-otp', async (req, res) => {
  const { email, otp } = req.body;
  if (!email || !otp) return res.status(400).json({ message: 'Missing fields' });
  try {
    const [rows] = await execute('SELECT id, expires_at, used FROM password_resets WHERE email = ? AND otp = ? ORDER BY id DESC LIMIT 1', [email, otp]);
    const row = rows[0];
    if (!row) return res.status(400).json({ message: 'Invalid OTP' });
    if (row.used) return res.status(400).json({ message: 'OTP already used' });
    if (new Date(row.expires_at) < new Date()) return res.status(400).json({ message: 'OTP expired' });
    return res.json({ message: 'OK' });
  } catch (err) {
    console.error('Failed to verify OTP:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Reset password
router.post('/reset', async (req, res) => {
  const { email, otp, password } = req.body;
  if (!email || !otp || !password) return res.status(400).json({ message: 'Missing fields' });
  try {
    const [rows] = await execute('SELECT id, expires_at, used FROM password_resets WHERE email = ? AND otp = ? ORDER BY id DESC LIMIT 1', [email, otp]);
    const row = rows[0];
    if (!row) return res.status(400).json({ message: 'Invalid OTP' });
    if (row.used) return res.status(400).json({ message: 'OTP already used' });
    if (new Date(row.expires_at) < new Date()) return res.status(400).json({ message: 'OTP expired' });
    const hashed = await bcrypt.hash(password, 10);
    await execute('UPDATE users SET password = ? WHERE email = ?', [hashed, email]);
    await execute('UPDATE password_resets SET used = 1 WHERE id = ?', [row.id]);
    return res.json({ message: 'Password updated' });
  } catch (err) {
    console.error('Failed to reset password:', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// optional logout route to support client-side logout (adds token to a simple in-memory blacklist)
router.post('/logout', auth, (req, res) => {
  const authHeader = req.headers.authorization;
  const token = authHeader && authHeader.split(' ')[1];
  if (token) auth.blacklist.add(token);
  return res.json({ message: 'Logged out' });
});
