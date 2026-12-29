require('dotenv').config();
const bcrypt = require('bcryptjs');
const pool = require('../db');
(async () => {
  const nama = process.env.ADMIN_NAMA || 'Administrator SIP4S';
  const email = process.env.ADMIN_EMAIL || 'admin@sip4s.local';
  const hash = await bcrypt.hash(process.env.ADMIN_PASSWORD || 'Admin123!', 10);
  await pool.query(
    `INSERT INTO users (nama,email,password,role) VALUES (?,?,?, 'admin')
     ON DUPLICATE KEY UPDATE nama=VALUES(nama), password=VALUES(password), role='admin'`, [nama, email, hash]);
  console.log(`Akun admin siap: ${email}`);
  await pool.end();
})().catch((e) => { console.error(e.message); process.exit(1); });