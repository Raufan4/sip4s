const { HttpError } = require('../util');

// Proses 1.2 (cek duplikat) + 1.3 (simpan) -> D3
async function createP4s(pool, b, extra = {}) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [dup] = await conn.query(
      'SELECT id_p4s FROM p4s WHERE nik_ketua=? OR (LOWER(nama_p4s)=LOWER(?) AND id_kabkota=?) LIMIT 1',
      [String(b.nik_ketua).trim(), b.nama_p4s.trim(), Number(b.id_kabkota)]);
    if (dup.length) throw new HttpError(409, 'Data P4S atau NIK ini sudah terdaftar');
    const [kab] = await conn.query('SELECT id_kabkota FROM kab_kota WHERE id_kabkota=?', [Number(b.id_kabkota)]);
    if (!kab.length) throw new HttpError(422, 'Kabupaten/Kota tidak ditemukan', { id_kabkota: 'Tidak valid' });

    const [r] = await conn.query(
      `INSERT INTO p4s (nama_p4s,nama_ketua,nik_ketua,alamat,telepon,komoditas,luas_lahan,jml_kelompoktani,id_kabkota,
                        thn_pembentukan,status_kepemilikan,id_balai,ekspor,komoditas_ekspor,keterangan)
       VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`,
      [b.nama_p4s.trim(), b.nama_ketua.trim(), String(b.nik_ketua).trim(), b.alamat.trim(), String(b.telepon).trim(),
       b.komoditas.trim(), Number(String(b.luas_lahan).replace(',', '.')), Number(b.jml_kelompoktani), Number(b.id_kabkota),
       extra.thn_pembentukan || null, extra.status_kepemilikan || null, extra.id_balai || null,
       extra.ekspor ? 1 : 0, extra.komoditas_ekspor || null, extra.keterangan || null]);
    const year = new Date().getFullYear();
    const no = `REG-${year}-${String(r.insertId).padStart(4, '0')}`;
    await conn.query('UPDATE p4s SET no_registrasi=? WHERE id_p4s=?', [no, r.insertId]);
    await conn.commit();
    return { id_p4s: r.insertId, no_registrasi: no };
  } catch (e) { await conn.rollback(); throw e; }
  finally { conn.release(); }
}
module.exports = { createP4s };