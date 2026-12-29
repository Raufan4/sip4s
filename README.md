# SIP4S - Sistem Pendataan P4S

Implementasi dari dokumen *Progress Perancangan Sistem P4S* (ERD, DFD, UI/UX).

```
sip4s/
├── database/      schema.sql, seed.sql, sample_data.sql   (MySQL)
├── backend/       REST API Node.js + Express + MySQL
├── flutter_app/   Aplikasi Android/iOS (Flutter)
└── docker-compose.yml   (opsional, MySQL siap pakai)
```

Aplikasi HP tidak terhubung langsung ke MySQL (tidak aman). Alurnya:
**Flutter  →  REST API (backend)  →  MySQL**.

## 1. Database (MySQL 8 / MariaDB 10.5+)
```bash
mysql -u root -p < database/schema.sql
mysql -u root -p < database/seed.sql          # kelas, kriteria + bobot, kab/kota, balai
mysql -u root -p < database/sample_data.sql   # OPSIONAL, data contoh (jalankan setelah langkah 2)
```
(atau `docker compose up -d` untuk menjalankan MySQL + schema + seed otomatis; password root: `rootpass`.)

## 2. Backend
```bash
cd backend
cp .env.example .env        # isi DB_PASSWORD dan JWT_SECRET
npm install
npm run seed-admin          # membuat akun admin (lihat ADMIN_* di .env)
npm start                   # http://localhost:3000
```
Akun awal: `admin@sip4s.local` / `Admin123!` → **segera ganti** di `.env` sebelum seed.

## 3. Aplikasi Flutter (Flutter 3.24+)
```bash
cd flutter_app
./setup.sh                  # sekali saja: membuat folder android/ios + izin internet
flutter run --dart-define=API_URL=http://192.168.1.10:3000
```
- Emulator Android: `http://10.0.2.2:3000` (default). HP fisik: pakai IP komputer di jaringan Wi-Fi yang sama.
- Rilis: `flutter build apk --dart-define=API_URL=https://domain-anda`. Gunakan HTTPS di produksi dan hapus `usesCleartextTraffic` di AndroidManifest.

## Endpoint utama
| Area | Endpoint | Proses DFD |
|---|---|---|
| Publik | `GET /api/public/kabkota`, `POST /api/public/pendaftaran`, `GET /api/public/status/:no` | 1.1, 1.2, 1.3, 1.5 |
| Auth | `POST /api/auth/login`, `GET /api/auth/me` | Login |
| Admin | `GET /api/admin/dashboard`, `GET/POST/PUT /api/admin/p4s`, `POST /api/admin/p4s/:id/verifikasi` | 1.4 |
| Bantuan | `POST /api/admin/p4s/:id/bantuan`, `DELETE /api/admin/bantuan/:id` | 2.0 |
| Penilaian | `GET /api/admin/penilaian/p4s/:id`, `POST /api/admin/penilaian` | 3.1 - 3.4 |
| Laporan | `GET /api/admin/laporan/rekap`, `GET /api/admin/laporan/excel` (khusus role admin) | 5.0 |

## Keputusan implementasi (di luar atau melengkapi dokumen)
1. **Celah rentang kelas (Tabel 10)** - dokumen meminta aturan ditetapkan. Dipakai: *kelas tertinggi yang nilai minimumnya ≤ total skor* (contoh 43,5 → Pratama; 95 → Utama). Skor < 23 = belum terklasifikasi. Ubah di `backend/src/services/scoring.js` (`tentukanKelas`) bila aturan resminya berbeda.
2. **Kolom tambahan** sesuai Bab 7.5: `p4s.no_registrasi`, `p4s.tgl_daftar`, `kelompok_kriteria.bobot`. Ditambah juga: `kab_kota.provinsi`, `p4s.status_verifikasi`, `p4s.id_kelas`, `users.nip`.
3. **Status**: `BARU DAFTAR / AKTIF / TIDAK AKTIF`; verifikasi `MENUNGGU / TERVERIFIKASI / DITOLAK`. *Setujui* → AKTIF + TERVERIFIKASI; *Tolak* → TIDAK AKTIF + DITOLAK.
4. **Perhitungan skor**: poin kelompok = rata-rata skor sub kriteria × bobot / 100; total = jumlah poin (contoh dokumen 88,37 → Utama). Server selalu menghitung ulang; aplikasi hanya menampilkan pratinjau.
5. **Laporan rekap** menghitung P4S berstatus AKTIF, menampilkan 5 wilayah teratas (bisa dibuka semua). Excel berisi 4 sheet: rekap, data P4S, bantuan, penilaian.
6. **Hak akses**: role `admin` dan `verifikator`. Verifikator dapat memverifikasi dan menilai, tetapi tidak bisa mengunduh Excel (proses 5.0).
7. NIK disamarkan di API; nilai penuh hanya lewat tombol *Tampilkan* (admin login). Halaman publik tidak menampilkan NIK/telepon.
8. **Belum ada layar** untuk proses 4.0 (kelola master & akun petugas) karena tidak ada di rancangan UI. Data master diisi lewat `seed.sql`; akun petugas lewat `npm run seed-admin`.
9. Nomor registrasi `REG-YYYY-XXXX` dibuat dari ID baris (unik) saat pendaftaran.
