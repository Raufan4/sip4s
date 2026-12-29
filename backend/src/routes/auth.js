const router = require('express').Router();
const bcrypt = require('bcryptjs');
const rateLimit = require('express-rate-limit');
const pool = require('../db');
const { wrap, HttpError } = require('../util');
const { sign, auth } = require('../middleware');

const limiter = rateLimit({ windowMs: 15 * 60 * 1000, max: 30, standardHeaders: true, legacyHeaders: false,
  message: { message: 'Terlalu banyak percobaan masuk, coba lagi nanti' } });

router.post('/login', limiter, wrap(async (req, res) => {
  const { identifier, password } = req.body || {};
  if (!identifier || !password) throw new HttpError(422, 'Email dan kata sandi wajib diisi');
  const [rows] = await pool.query('SELECT * FROM users WHERE email=? LIMIT 1', [identifier]);
  const u = rows[0];
  if (!u || !(await bcrypt.compare(password, u.password))) throw new HttpError(401, 'Email atau kata sandi salah');
  res.json({ token: sign(u), user: { id_user: u.id_user, nama: u.nama, email: u.email, role: u.role } });
}));

router.get('/me', auth, wrap(async (req, res) => {
  const [rows] = await pool.query('SELECT id_user,nama,email,role FROM users WHERE id_user=?', [req.user.id]);
  if (!rows.length) throw new HttpError(401, 'Akun tidak ditemukan');
  res.json(rows[0]);
}));
module.exports = router;