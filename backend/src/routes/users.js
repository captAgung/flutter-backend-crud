const express = require('express');
const router = express.Router();
const pool = require('../db');
const auth = require('../middleware/auth');
const ensureRole = require('../middleware/ensureRole');

// GET profile (protected) - only for customers
router.get('/profile', auth, ensureRole('customer'), async (req, res) => {
  try {
      const [rows] = await pool.execute('SELECT id, name, email, role, created_at, last_login FROM users WHERE id = ?', [req.user.id]);
    if (!rows.length) return res.status(404).json({ message: 'Not found' });
    return res.json(rows[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Update profile (protected) - only for customers
router.put('/profile', auth, ensureRole('customer'), async (req, res) => {
  const { name, email, password } = req.body;
  if (!name || !email) return res.status(400).json({ message: 'Missing fields' });
  try {
    // check if email already used by other user
    const [rows] = await pool.execute('SELECT id FROM users WHERE email = ? AND id != ?', [email, req.user.id]);
    if (rows.length) return res.status(400).json({ message: 'Email already in use' });
    let hashed = null;
    if (password && password.length > 0) {
      const bcrypt = require('bcrypt');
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

// Delete profile (protected) - only for customers
router.delete('/profile', auth, ensureRole('customer'), async (req, res) => {
  try {
    // revoke current token for safety
    const authHeader = req.headers.authorization;
    const token = authHeader && authHeader.split(' ')[1];
    if (token) await pool.execute('INSERT OR IGNORE INTO revoked_tokens (token) VALUES (?)', [token]);
    await pool.execute('DELETE FROM users WHERE id = ?', [req.user.id]);
    return res.json({ message: 'Deleted' });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Admin: list users
router.get('/', auth, async (req, res) => {
  try {
    if (!req.user || req.user.role !== 'admin') return res.status(403).json({ message: 'Forbidden' });
    // return all users from the Foodia DB (include created_at and last_login)
    const [rows] = await pool.execute('SELECT id, name, email, role, created_at, last_login FROM users ORDER BY id DESC');
    console.log('/api/users returned rows=', Array.isArray(rows) ? rows.length : 0);
    return res.json(rows);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Admin: delete user by id
router.delete('/:id', auth, async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (Number.isNaN(id)) return res.status(400).json({ message: 'Invalid id' });
  try {
    if (!req.user || req.user.role !== 'admin') return res.status(403).json({ message: 'Forbidden' });
    await pool.execute('DELETE FROM users WHERE id = ?', [id]);
    return res.json({ message: 'Deleted' });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Admin: get user by id
router.get('/:id', auth, async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (Number.isNaN(id)) return res.status(400).json({ message: 'Invalid id' });
  try {
    if (!req.user || req.user.role !== 'admin') return res.status(403).json({ message: 'Forbidden' });
    const [rows] = await pool.execute('SELECT id, name, email, role, last_login FROM users WHERE id = ? LIMIT 1', [id]);
    if (!rows || !rows.length) return res.status(404).json({ message: 'Not found' });
    return res.json(rows[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

// Admin: update user by id
router.put('/:id', auth, async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (Number.isNaN(id)) return res.status(400).json({ message: 'Invalid id' });
  const { name, email, role, password } = req.body;
  try {
    if (!req.user || req.user.role !== 'admin') return res.status(403).json({ message: 'Forbidden' });
    // basic validation
    if (!name || !email) return res.status(400).json({ message: 'Missing fields' });
    // check if email already used by other user
    const [rows] = await pool.execute('SELECT id FROM users WHERE email = ? AND id != ?', [email, id]);
    if (rows.length) return res.status(400).json({ message: 'Email already in use' });
    let hashed = null;
    if (password && password.length > 0) {
      const bcrypt = require('bcrypt');
      hashed = await bcrypt.hash(password, 10);
    }
    if (hashed) {
      await pool.execute('UPDATE users SET name = ?, email = ?, role = ?, password = ? WHERE id = ?', [name, email, role || 'customer', hashed, id]);
    } else {
      await pool.execute('UPDATE users SET name = ?, email = ?, role = ? WHERE id = ?', [name, email, role || 'customer', id]);
    }
    const [u] = await pool.execute('SELECT id, name, email, role, last_login FROM users WHERE id = ?', [id]);
    return res.json(u[0]);
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: 'Server error' });
  }
});

module.exports = router;
