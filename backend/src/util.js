class HttpError extends Error {
  constructor(status, message, errors) { super(message); this.status = status; this.errors = errors; }
}
const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

const maskNik = (nik) => (nik && nik.length === 16 ? `${nik.slice(0, 4)}••••••••${nik.slice(-4)}` : nik);
const labelKab = `CONCAT(IF(k.jenis='Kabupaten','Kab. ','Kota '), k.nama)`;

// ---- Validasi formulir P4S (Tabel 14) ----
function validateP4s(b, { admin = false } = {}) {
  const e = {};
  const s = (v) => (v === undefined || v === null ? '' : String(v).trim());
  if (!s(b.nama_p4s)) e.nama_p4s = 'Nama P4S wajib diisi';
  if (!s(b.komoditas)) e.komoditas = 'Komoditas unggulan wajib diisi';
  const luas = Number(String(b.luas_lahan ?? '').replace(',', '.'));
  if (s(b.luas_lahan) === '' || Number.isNaN(luas) || luas < 0) e.luas_lahan = 'Luas lahan harus berupa angka';
  const jml = Number(b.jml_kelompoktani);
  if (s(b.jml_kelompoktani) === '' || !Number.isInteger(jml) || jml < 0) e.jml_kelompoktani = 'Jumlah poktan harus bilangan bulat';
  if (!s(b.nama_ketua)) e.nama_ketua = 'Nama ketua wajib diisi';
  if (!/^\d{16}$/.test(s(b.nik_ketua))) e.nik_ketua = 'NIK harus 16 digit angka';
  if (!/^08\d{8,12}$/.test(s(b.telepon))) e.telepon = 'Format telepon 08xxxxxxxxxx';
  if (!Number.isInteger(Number(b.id_kabkota)) || !Number(b.id_kabkota)) e.id_kabkota = 'Kabupaten/Kota wajib dipilih';
  if (!s(b.alamat)) e.alamat = 'Alamat lengkap wajib diisi';
  if (admin && s(b.thn_pembentukan) !== '' && !/^(19|20)\d{2}$/.test(s(b.thn_pembentukan))) e.thn_pembentukan = 'Tahun tidak valid';
  return e;
}

// Skema database versi web: kelas diambil dari penilaian terakhir, status verifikasi diturunkan dari status
const joinKelas = `LEFT JOIN penilaian n ON n.id_penilaian=(SELECT MAX(id_penilaian) FROM penilaian WHERE id_p4s=p.id_p4s)
  LEFT JOIN kelas_p4s kl ON kl.id_kelas=n.id_kelas`;
const verif = `CASE p.status WHEN 'AKTIF' THEN 'TERVERIFIKASI' WHEN 'TIDAK AKTIF' THEN 'DITOLAK' ELSE 'MENUNGGU' END`;

module.exports = { HttpError, wrap, maskNik, labelKab, joinKelas, verif, validateP4s };