const jwt = require('jsonwebtoken');
const { HttpError } = require('./util');
const SECRET = process.env.JWT_SECRET || 'dev-secret-ubah-di-produksi';

function sign(user) {
  return jwt.sign({ id: user.id_user, role: user.role, nama: user.nama }, SECRET, { expiresIn: '12h' });
}
function auth(req, _res, next) {
  const h = req.headers.authorization || '';
  if (!h.startsWith('Bearer ')) return next(new HttpError(401, 'Silakan masuk terlebih dahulu'));
  try { req.user = jwt.verify(h.slice(7), SECRET); next(); }
  catch { next(new HttpError(401, 'Sesi berakhir, silakan masuk kembali')); }
}
// Proses 5.0: ekspor hanya untuk admin
function adminOnly(req, _res, next) {
  if (req.user?.role !== 'admin') return next(new HttpError(403, 'Fitur ini khusus admin'));
  next();
}
module.exports = { sign, auth, adminOnly };
