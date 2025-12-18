const express = require('express');
const router = express.Router();
const pool = require('../db');
const auth = require('../middleware/auth');
const ensureRole = require('../middleware/ensureRole');
const bcrypt = require('bcrypt');

// Admin: get own profile
router.get('/profile', auth, ensureRole('admin'), async (req, res) => {
  try {
    const [rows] = await pool.execute('SELECT id, name, email, role FROM users WHERE id = ?', [req.user.id]);
    if (!rows.length) return res.status(404).json({ message: 'Not found' });
    return res.json(rows[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Admin: update own profile
router.put('/profile', auth, ensureRole('admin'), async (req, res) => {
  const { name, email, password } = req.body;
  if (!name || !email) return res.status(400).json({ message: 'Missing fields' });
  try {
    const [rows] = await pool.execute('SELECT id FROM users WHERE email = ? AND id != ?', [email, req.user.id]);
    if (rows.length) return res.status(400).json({ message: 'Email already in use' });
    let hashed = null;
    if (password && password.length > 0) {
      hashed = await bcrypt.hash(password, 10);
    }
    if (hashed) {
      await pool.execute('UPDATE users SET name = ?, email = ?, password = ? WHERE id = ?', [name, email, hashed, req.user.id]);
    } else {
      await pool.execute('UPDATE users SET name = ?, email = ? WHERE id = ?', [name, email, req.user.id]);
    }
    const [u] = await pool.execute('SELECT id, name, email, role FROM users WHERE id = ?', [req.user.id]);
    return res.json(u[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Admin: manage users
// List users
router.get('/users', auth, ensureRole('admin'), async (req, res) => {
  try {
    const [rows] = await pool.execute('SELECT id, name, email, role FROM users ORDER BY id');
    return res.json(rows);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Get user
router.get('/users/:id', auth, ensureRole('admin'), async (req, res) => {
  try {
    const [rows] = await pool.execute('SELECT id, name, email, role FROM users WHERE id = ?', [req.params.id]);
    if (!rows.length) return res.status(404).json({ message: 'Not found' });
    return res.json(rows[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Create user
router.post('/users', auth, ensureRole('admin'), async (req, res) => {
  const { name, email, password, role } = req.body;
  if (!name || !email || !password) return res.status(400).json({ message: 'Missing fields' });
  try {
    const [existing] = await pool.execute('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length) return res.status(400).json({ message: 'Email already in use' });
    const hashed = await bcrypt.hash(password, 10);
    const userRole = role || 'customer';
    const [r] = await pool.execute('INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)', [name, email, hashed, userRole]);
    return res.status(201).json({ id: r.insertId, name, email, role: userRole });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Update user
router.put('/users/:id', auth, ensureRole('admin'), async (req, res) => {
  const { name, email, password, role } = req.body;
  if (!name || !email) return res.status(400).json({ message: 'Missing fields' });
  try {
    const [exist] = await pool.execute('SELECT id FROM users WHERE email = ? AND id != ?', [email, req.params.id]);
    if (exist.length) return res.status(400).json({ message: 'Email already in use' });
    let hashed = null;
    if (password && password.length > 0) {
      hashed = await bcrypt.hash(password, 10);
    }
    if (hashed) {
      await pool.execute('UPDATE users SET name = ?, email = ?, password = ?, role = ? WHERE id = ?', [name, email, hashed, role || 'customer', req.params.id]);
    } else {
      await pool.execute('UPDATE users SET name = ?, email = ?, role = ? WHERE id = ?', [name, email, role || 'customer', req.params.id]);
    }
    const [u] = await pool.execute('SELECT id, name, email, role FROM users WHERE id = ?', [req.params.id]);
    return res.json(u[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Delete user
router.delete('/users/:id', auth, ensureRole('admin'), async (req, res) => {
  try {
    await pool.execute('DELETE FROM users WHERE id = ?', [req.params.id]);
    return res.json({ message: 'Deleted' });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

module.exports = router;
