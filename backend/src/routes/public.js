const router = require('express').Router();
const pool = require('../db');
const { wrap, HttpError, validateP4s, labelKab, joinKelas, verif } = require('../util');
const { createP4s } = require('../services/p4sService');

// Pilihan Kabupaten/Kota dari data master (D2)
router.get('/kabkota', wrap(async (_req, res) => {
  const [rows] = await pool.query(
    `SELECT k.id_kabkota, ${labelKab} AS nama FROM kab_kota k ORDER BY k.nama`);
  res.json(rows);
}));

// Proses 1.1 - 1.3
router.post('/pendaftaran', wrap(async (req, res) => {
  const errors = validateP4s(req.body);
  if (Object.keys(errors).length) throw new HttpError(422, Object.values(errors)[0], errors);
  const out = await createP4s(pool, req.body);
  res.status(201).json({ no_registrasi: out.no_registrasi, status: 'BARU DAFTAR' });
}));

// Proses 1.5 - tanpa NIK & telepon
router.get('/status/:no', wrap(async (req, res) => {
  const no = String(req.params.no || '').trim().toUpperCase();
  if (!/^REG-\d{4}-\d{4,}$/.test(no)) throw new HttpError(422, 'Format nomor registrasi: REG-YYYY-XXXX');
  const [rows] = await pool.query(
    `SELECT p.no_registrasi, p.nama_p4s, p.status, ${verif} AS status_verifikasi, p.tgl_daftar AS updated_at, p.keterangan,
            ${labelKab} AS kabupaten, kl.nama_kelas
       FROM p4s p JOIN kab_kota k ON k.id_kabkota=p.id_kabkota
       ${joinKelas} WHERE p.no_registrasi=?`, [no]);
  if (!rows.length) throw new HttpError(404, 'Nomor registrasi tidak ditemukan');
  const p = rows[0];
  res.json({
    no_registrasi: p.no_registrasi, nama_p4s: p.nama_p4s,
    lokasi: p.kabupaten, status: p.status,
    kelas: p.nama_kelas, status_verifikasi: p.status_verifikasi, updated_at: p.updated_at,
    catatan: p.status_verifikasi === 'DITOLAK' ? p.keterangan : null,
    tahap: [
      { label: 'Terdaftar dalam basis data', selesai: true },
      { label: 'Menunggu tinjauan berkas', selesai: p.status_verifikasi !== 'MENUNGGU' },
      { label: 'Status operasional terverifikasi', selesai: p.status_verifikasi === 'TERVERIFIKASI' },
    ],
  });
}));
module.exports = router;