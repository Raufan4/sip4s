const router = require('express').Router();
const ExcelJS = require('exceljs');
const pool = require('../db');
const { wrap, HttpError, maskNik, labelKab, joinKelas, verif, validateP4s } = require('../util');
const bcrypt = require('bcryptjs');
const { auth, adminOnly } = require('../middleware');
const { createP4s } = require('../services/p4sService');
const { hitungSkor, tentukanKelas } = require('../services/scoring');

router.use(auth);

// ---------- Master (D2) ----------
router.get('/master', wrap(async (_req, res) => {
  const [kab] = await pool.query(`SELECT k.id_kabkota, ${labelKab} AS nama FROM kab_kota k ORDER BY k.nama`);
  const [balai] = await pool.query('SELECT id_balai, nama_balai FROM balai_pembina ORDER BY nama_balai');
  const [kelas] = await pool.query('SELECT * FROM kelas_p4s ORDER BY nilai_min');
  const [kelompok] = await pool.query('SELECT * FROM kelompok_kriteria ORDER BY id_kelompok');
  res.json({ kabkota: kab, balai, kelas, kelompok });
}));

// ---------- Beranda admin ----------
router.get('/dashboard', wrap(async (_req, res) => {
  const [[c]] = await pool.query(
    `SELECT COUNT(*) AS total, COALESCE(SUM(status='BARU DAFTAR'),0) AS baru, COALESCE(SUM(status='AKTIF'),0) AS aktif FROM p4s`);
  const [recent] = await pool.query(
    `SELECT p.id_p4s, p.nama_p4s, p.nama_ketua, ${labelKab} AS kabupaten, p.tgl_daftar, p.status
       FROM p4s p JOIN kab_kota k ON k.id_kabkota=p.id_kabkota
      WHERE p.status='BARU DAFTAR' ORDER BY p.tgl_daftar DESC LIMIT 5`);
  res.json({ total: c.total, pendaftar_baru: c.baru, aktif: c.aktif, terbaru: recent });
}));

// ---------- Data P4S ----------
router.get('/p4s', wrap(async (req, res) => {
  const page = Math.max(1, parseInt(req.query.page) || 1);
  const limit = Math.min(50, Math.max(1, parseInt(req.query.limit) || 10));
  const where = []; const args = [];
  if (req.query.search) {
    const q = `%${req.query.search}%`;
    where.push('(p.nama_p4s LIKE ? OR p.nama_ketua LIKE ? OR k.nama LIKE ?)'); args.push(q, q, q);
  }
  if (req.query.status) { where.push('p.status=?'); args.push(req.query.status); }
  if (req.query.kelas) { where.push('kl.nama_kelas=?'); args.push(req.query.kelas); }
  const w = where.length ? `WHERE ${where.join(' AND ')}` : '';
  const from = `FROM p4s p JOIN kab_kota k ON k.id_kabkota=p.id_kabkota ${joinKelas} ${w}`;
  const [[{ total }]] = await pool.query(`SELECT COUNT(*) AS total ${from}`, args);
  const [rows] = await pool.query(
    `SELECT p.id_p4s, p.nama_p4s, ${labelKab} AS kabupaten, p.status, kl.nama_kelas AS kelas
     ${from} ORDER BY p.tgl_daftar DESC, p.id_p4s DESC LIMIT ? OFFSET ?`, [...args, limit, (page - 1) * limit]);
  res.json({ data: rows, total, page, pages: Math.max(1, Math.ceil(total / limit)) });
}));

async function getP4s(id) {
  const [rows] = await pool.query(
    `SELECT p.*, ${labelKab} AS kabupaten, ${verif} AS status_verifikasi, p.tgl_daftar AS updated_at, b.nama_balai, kl.nama_kelas AS kelas
       FROM p4s p JOIN kab_kota k ON k.id_kabkota=p.id_kabkota
       LEFT JOIN balai_pembina b ON b.id_balai=p.id_balai
       ${joinKelas} WHERE p.id_p4s=?`, [id]);
  if (!rows.length) throw new HttpError(404, 'Data P4S tidak ditemukan');
  return rows[0];
}

router.get('/p4s/:id', wrap(async (req, res) => {
  const p = await getP4s(req.params.id);
  const [bantuan] = await pool.query('SELECT id_bantuan, jenis_bantuan, tahun FROM bantuan_p4s WHERE id_p4s=? ORDER BY tahun DESC', [p.id_p4s]);
  res.json({ ...p, nik_ketua: maskNik(p.nik_ketua), bantuan });
}));

router.get('/p4s/:id/nik', wrap(async (req, res) => {   // tombol "Tampilkan"
  const p = await getP4s(req.params.id);
  res.json({ nik_ketua: p.nik_ketua });
}));

router.get('/p4s/:id/edit', wrap(async (req, res) => res.json(await getP4s(req.params.id))));

router.post('/p4s', wrap(async (req, res) => {
  const errors = validateP4s(req.body, { admin: true });
  if (Object.keys(errors).length) throw new HttpError(422, Object.values(errors)[0], errors);
  const out = await createP4s(pool, req.body, req.body);
  res.status(201).json(out);
}));

router.put('/p4s/:id', wrap(async (req, res) => {
  const b = req.body;
  const errors = validateP4s(b, { admin: true });
  if (Object.keys(errors).length) throw new HttpError(422, Object.values(errors)[0], errors);
  await getP4s(req.params.id);
  const [dup] = await pool.query('SELECT id_p4s FROM p4s WHERE LOWER(nama_p4s)=LOWER(?) AND id_kabkota=? AND id_p4s<>?',
    [b.nama_p4s.trim(), Number(b.id_kabkota), req.params.id]);
  if (dup.length) throw new HttpError(409, 'P4S dengan nama tersebut sudah ada di kabupaten/kota ini');
  const status = ['BARU DAFTAR', 'AKTIF', 'TIDAK AKTIF'].includes(b.status) ? b.status : undefined;
  await pool.query(
    `UPDATE p4s SET nama_p4s=?, nama_ketua=?, nik_ketua=?, alamat=?, telepon=?, komoditas=?, luas_lahan=?, jml_kelompoktani=?,
       id_kabkota=?, thn_pembentukan=?, status_kepemilikan=?, id_balai=?, ekspor=?, komoditas_ekspor=?, keterangan=?,
       status=COALESCE(?, status) WHERE id_p4s=?`,
    [b.nama_p4s.trim(), b.nama_ketua.trim(), String(b.nik_ketua).trim(), b.alamat.trim(), String(b.telepon).trim(),
     b.komoditas.trim(), Number(String(b.luas_lahan).replace(',', '.')), Number(b.jml_kelompoktani), Number(b.id_kabkota),
     b.thn_pembentukan || null, b.status_kepemilikan || null, b.id_balai || null, b.ekspor ? 1 : 0,
     b.komoditas_ekspor || null, b.keterangan || null, status || null, req.params.id]);
  res.json({ ok: true });
}));

// Proses 1.4 - Setujui / Tolak
router.post('/p4s/:id/verifikasi', wrap(async (req, res) => {
  const { aksi, keterangan } = req.body || {};
  await getP4s(req.params.id);
  if (aksi === 'setujui')
    await pool.query(`UPDATE p4s SET status='AKTIF' WHERE id_p4s=?`, [req.params.id]);
  else if (aksi === 'tolak')
    await pool.query(`UPDATE p4s SET status='TIDAK AKTIF', keterangan=COALESCE(?,keterangan) WHERE id_p4s=?`,
      [keterangan || null, req.params.id]);
  else throw new HttpError(422, "Aksi harus 'setujui' atau 'tolak'");
  res.json({ ok: true });
}));

// ---------- Bantuan (proses 2.0) ----------
router.post('/p4s/:id/bantuan', wrap(async (req, res) => {
  const { jenis_bantuan, tahun } = req.body || {};
  if (!jenis_bantuan || !/^(19|20)\d{2}$/.test(String(tahun))) throw new HttpError(422, 'Jenis bantuan dan tahun (YYYY) wajib diisi');
  await getP4s(req.params.id);
  await pool.query('INSERT INTO bantuan_p4s (jenis_bantuan,tahun,id_p4s) VALUES (?,?,?)', [jenis_bantuan.trim(), tahun, req.params.id]);
  res.status(201).json({ ok: true });
}));
router.delete('/bantuan/:id', wrap(async (req, res) => {
  await pool.query('DELETE FROM bantuan_p4s WHERE id_bantuan=?', [req.params.id]);
  res.json({ ok: true });
}));

// ---------- Penilaian (proses 3.x) ----------
async function loadKelompok() {
  const [kel] = await pool.query('SELECT * FROM kelompok_kriteria ORDER BY id_kelompok');
  const [subs] = await pool.query('SELECT * FROM sub_kriteria ORDER BY urutan');
  return kel.map((k) => ({ ...k, subs: subs.filter((s) => s.id_kelompok === k.id_kelompok) }));
}

router.get('/penilaian/p4s/:id', wrap(async (req, res) => {          // 3.1 siapkan form
  const p = await getP4s(req.params.id);
  const kelompok = await loadKelompok();
  const [kelas] = await pool.query('SELECT * FROM kelas_p4s ORDER BY nilai_min');
  const [last] = await pool.query('SELECT id_penilaian FROM penilaian WHERE id_p4s=? ORDER BY id_penilaian DESC LIMIT 1', [p.id_p4s]);
  let skor = {};
  if (last.length) {
    const [d] = await pool.query('SELECT id_sub, skor FROM detail_penilaian WHERE id_penilaian=?', [last[0].id_penilaian]);
    d.forEach((x) => { skor[x.id_sub] = x.skor; });
  }
  res.json({
    p4s: { id_p4s: p.id_p4s, nama_p4s: p.nama_p4s, no_registrasi: p.no_registrasi, kabupaten: p.kabupaten, kelas: p.kelas },
    kelompok: kelompok.map((k) => ({ ...k, subs: k.subs.map((s) => ({ ...s, skor: skor[s.id_sub] ?? null })) })),
    kelas,
  });
}));

router.post('/penilaian', wrap(async (req, res) => {                 // 3.2 - 3.4
  const { id_p4s, skor } = req.body || {};
  await getP4s(id_p4s);
  const kelompok = await loadKelompok();
  const map = {};
  (Array.isArray(skor) ? skor : []).forEach((s) => { map[s.id_sub] = Number(s.skor); });
  for (const k of kelompok) for (const s of k.subs) {
    const v = map[s.id_sub];
    if (v === undefined || Number.isNaN(v) || v < 0 || v > 100)
      throw new HttpError(422, `Skor "${s.nama_sub}" harus diisi dengan angka 0 sampai 100`);
  }
  const { total, perKelompok } = hitungSkor(kelompok, map);           // 3.3
  const [kelasList] = await pool.query('SELECT * FROM kelas_p4s');
  const kelas = tentukanKelas(kelasList, total);

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [r] = await conn.query(
      'INSERT INTO penilaian (tahun,jenis,total_skor,id_p4s,id_kelas,id_user) VALUES (?,?,?,?,?,?)',
      [new Date().getFullYear(), 'Klasifikasi', total, id_p4s, kelas?.id_kelas || null, req.user.id]);
    for (const k of kelompok) for (const s of k.subs)
      await conn.query('INSERT INTO detail_penilaian (id_penilaian,id_sub,skor) VALUES (?,?,?)', [r.insertId, s.id_sub, map[s.id_sub]]);
    await conn.commit();
  } catch (e) { await conn.rollback(); throw e; } finally { conn.release(); }
  res.status(201).json({ total_skor: total, kelas: kelas?.nama_kelas || null, per_kelompok: perKelompok });
}));

// ---------- Laporan (proses 5.0) ----------
async function rekap({ kabkota, kelas, limit }) {
  const args = []; let extra = '';
  if (kabkota) { extra += ' AND k.id_kabkota=?'; args.push(kabkota); }
  const kelasFilter = kelas ? 'AND kl.nama_kelas=?' : ''; if (kelas) args.push(kelas);
  const lim = limit > 0 ? `LIMIT ${Number(limit)}` : '';
  const [rows] = await pool.query(
    `SELECT ${labelKab} AS kabupaten, COUNT(*) AS jumlah,
            COALESCE(SUM(kl.nama_kelas='Pratama'),0) AS pratama, COALESCE(SUM(kl.nama_kelas='Madya'),0) AS madya,
            COALESCE(SUM(kl.nama_kelas='Utama'),0) AS utama, COALESCE(SUM(kl.nama_kelas='Aditama'),0) AS aditama
       FROM p4s p JOIN kab_kota k ON k.id_kabkota=p.id_kabkota ${joinKelas}
      WHERE 1=1 ${extra} ${kelasFilter}
      GROUP BY k.id_kabkota ORDER BY jumlah DESC, k.nama ${lim}`, args);
  const total = rows.reduce((a, r) => ({ jumlah: a.jumlah + r.jumlah, pratama: a.pratama + r.pratama, madya: a.madya + r.madya,
    utama: a.utama + r.utama, aditama: a.aditama + r.aditama }), { jumlah: 0, pratama: 0, madya: 0, utama: 0, aditama: 0 });
  return { rows, total };
}

router.get('/laporan/rekap', wrap(async (req, res) => {
  const limit = req.query.limit === undefined ? 5 : parseInt(req.query.limit);
  const out = await rekap({ kabkota: req.query.kabkota, kelas: req.query.kelas, limit });
  res.json({ ...out, diperbarui: new Date().toISOString() });
}));

router.get('/laporan/excel', adminOnly, wrap(async (_req, res) => {
  const wb = new ExcelJS.Workbook(); wb.creator = 'SIP4S';
  const head = (ws) => { ws.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
    ws.getRow(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF1B5E37' } }; ws.views = [{ state: 'frozen', ySplit: 1 }]; };

  const { rows, total } = await rekap({ limit: 0 });
  const w1 = wb.addWorksheet('Rekap Kab-Kota');
  w1.columns = [{ header: 'No', width: 6 }, { header: 'Kabupaten/Kota', width: 28 }, { header: 'Jumlah P4S', width: 12 },
    { header: 'Pratama', width: 10 }, { header: 'Madya', width: 10 }, { header: 'Utama', width: 10 }, { header: 'Aditama', width: 10 }];
  rows.forEach((r, i) => w1.addRow([i + 1, r.kabupaten, r.jumlah, r.pratama, r.madya, r.utama, r.aditama]));
  w1.addRow(['', 'TOTAL', total.jumlah, total.pratama, total.madya, total.utama, total.aditama]).font = { bold: true };
  head(w1);

  const [p4s] = await pool.query(
    `SELECT p.no_registrasi, p.nama_p4s, p.nama_ketua, p.nik_ketua, p.telepon, p.alamat, ${labelKab} AS kabupaten,
            b.nama_balai, p.thn_pembentukan, p.komoditas, p.luas_lahan, p.jml_kelompoktani, p.status_kepemilikan,
            p.ekspor, p.komoditas_ekspor, p.status, ${verif} AS status_verifikasi, kl.nama_kelas, p.tgl_daftar
       FROM p4s p JOIN kab_kota k ON k.id_kabkota=p.id_kabkota LEFT JOIN balai_pembina b ON b.id_balai=p.id_balai
       ${joinKelas} ORDER BY p.id_p4s`);
  const w2 = wb.addWorksheet('Data P4S');
  w2.columns = ['No Registrasi', 'Nama P4S', 'Nama Ketua', 'NIK Ketua', 'Telepon', 'Alamat', 'Kabupaten/Kota', 'Balai Pembina',
    'Tahun Pembentukan', 'Komoditas', 'Luas Lahan (Ha)', 'Jumlah Poktan', 'Status Kepemilikan', 'Ekspor', 'Komoditas Ekspor',
    'Status', 'Verifikasi', 'Kelas', 'Tanggal Daftar'].map((h) => ({ header: h, width: 20 }));
  p4s.forEach((r) => w2.addRow([r.no_registrasi, r.nama_p4s, r.nama_ketua, String(r.nik_ketua), r.telepon, r.alamat, r.kabupaten,
    r.nama_balai, r.thn_pembentukan, r.komoditas, r.luas_lahan, r.jml_kelompoktani, r.status_kepemilikan, r.ekspor ? 'Ya' : 'Tidak',
    r.komoditas_ekspor, r.status, r.status_verifikasi, r.nama_kelas, r.tgl_daftar]));
  head(w2);

  const [bt] = await pool.query(`SELECT p.nama_p4s, b.jenis_bantuan, b.tahun FROM bantuan_p4s b JOIN p4s p ON p.id_p4s=b.id_p4s ORDER BY b.tahun DESC`);
  const w3 = wb.addWorksheet('Bantuan');
  w3.columns = [{ header: 'Nama P4S', width: 32 }, { header: 'Jenis Bantuan', width: 32 }, { header: 'Tahun', width: 10 }];
  bt.forEach((r) => w3.addRow([r.nama_p4s, r.jenis_bantuan, r.tahun])); head(w3);

  const [pn] = await pool.query(
    `SELECT p.nama_p4s, n.tahun, n.jenis, n.total_skor, kl.nama_kelas, u.nama AS penilai
       FROM penilaian n JOIN p4s p ON p.id_p4s=n.id_p4s LEFT JOIN kelas_p4s kl ON kl.id_kelas=n.id_kelas
       JOIN users u ON u.id_user=n.id_user ORDER BY n.id_penilaian DESC`);
  const w4 = wb.addWorksheet('Penilaian');
  w4.columns = ['Nama P4S', 'Tahun', 'Jenis', 'Total Skor', 'Kelas', 'Penilai'].map((h) => ({ header: h, width: 22 }));
  pn.forEach((r) => w4.addRow([r.nama_p4s, r.tahun, r.jenis, r.total_skor, r.nama_kelas, r.penilai])); head(w4);

  res.setHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  res.setHeader('Content-Disposition', 'attachment; filename="laporan-sip4s.xlsx"');
  await wb.xlsx.write(res); res.end();
}));

// ---------- Bantuan (semua P4S) ----------
router.get('/bantuan', wrap(async (_req, res) => {
  const [data] = await pool.query(
    'SELECT b.id_bantuan, b.jenis_bantuan, b.tahun, p.nama_p4s FROM bantuan_p4s b JOIN p4s p ON p.id_p4s=b.id_p4s ORDER BY b.id_bantuan DESC');
  const [p4s] = await pool.query('SELECT id_p4s, nama_p4s FROM p4s ORDER BY nama_p4s');
  res.json({ data, p4s });
}));

// ---------- Data Master & Akun ----------
const wajib = (v, pesan) => { const s = String(v ?? '').trim(); if (!s) throw new HttpError(422, pesan); return s; };
const sandiValid = (v) => { if (String(v ?? '').length < 8) throw new HttpError(422, 'Kata sandi minimal 8 karakter'); return bcrypt.hash(String(v), 10); };

router.post('/master/kabkota', adminOnly, wrap(async (req, res) => {
  const jenis = req.body.jenis === 'Kota' ? 'Kota' : 'Kabupaten';
  await pool.query('INSERT INTO kab_kota (nama,jenis) VALUES (?,?)', [wajib(req.body.nama, 'Nama wajib diisi'), jenis]);
  res.status(201).json({ ok: true });
}));
router.post('/master/balai', adminOnly, wrap(async (req, res) => {
  await pool.query('INSERT INTO balai_pembina (nama_balai) VALUES (?)', [wajib(req.body.nama, 'Nama balai wajib diisi')]);
  res.status(201).json({ ok: true });
}));
router.put('/master/bobot', adminOnly, wrap(async (req, res) => {
  const list = Object.entries(req.body.bobot || {}).map(([id, v]) => [Number(v), Number(id)]);
  if (list.some(([v]) => !Number.isInteger(v) || v < 0) || list.reduce((t, [v]) => t + v, 0) !== 100)
    throw new HttpError(422, 'Bobot harus bilangan bulat dengan jumlah 100');
  for (const x of list) await pool.query('UPDATE kelompok_kriteria SET bobot=? WHERE id_kelompok=?', x);
  res.json({ ok: true });
}));
router.put('/master/kelas', adminOnly, wrap(async (req, res) => {
  const list = (req.body.kelas || []).map((k) => [Number(k.nilai_min), Number(k.nilai_maks), Number(k.id_kelas)]);
  if (list.some(([a, b]) => !(a >= 0 && b <= 100 && a <= b))) throw new HttpError(422, 'Rentang nilai tidak valid (0 sampai 100)');
  for (const x of list) await pool.query('UPDATE kelas_p4s SET nilai_min=?, nilai_maks=? WHERE id_kelas=?', x);
  res.json({ ok: true });
}));
router.post('/master/akun', adminOnly, wrap(async (req, res) => {
  const nama = wajib(req.body.nama, 'Nama wajib diisi');
  const email = wajib(req.body.email, 'Email wajib diisi');
  const hash = await sandiValid(req.body.password);
  const [ada] = await pool.query('SELECT 1 FROM users WHERE email=?', [email]);
  if (ada.length) throw new HttpError(409, 'Email sudah dipakai');
  await pool.query("INSERT INTO users (nama,email,password,role) VALUES (?,?,?,'admin')", [nama, email, hash]);
  res.status(201).json({ ok: true });
}));
router.put('/master/sandi', wrap(async (req, res) => {
  await pool.query('UPDATE users SET password=? WHERE id_user=?', [await sandiValid(req.body.password), req.user.id]);
  res.json({ ok: true });
}));

module.exports = router;