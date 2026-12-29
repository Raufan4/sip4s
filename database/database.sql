DROP DATABASE IF EXISTS sip4s; -- PERHATIAN: menghapus data lama
CREATE DATABASE sip4s CHARACTER SET utf8mb4;
USE sip4s;
CREATE TABLE kab_kota(id_kabkota INT AUTO_INCREMENT PRIMARY KEY,nama VARCHAR(100),jenis VARCHAR(20));
CREATE TABLE balai_pembina(id_balai INT AUTO_INCREMENT PRIMARY KEY,nama_balai VARCHAR(100));
CREATE TABLE p4s(id_p4s INT AUTO_INCREMENT PRIMARY KEY,no_registrasi VARCHAR(20) UNIQUE,tgl_daftar DATETIME DEFAULT CURRENT_TIMESTAMP,
nama_p4s VARCHAR(150),nama_ketua VARCHAR(100),nik_ketua CHAR(16),alamat TEXT,telepon VARCHAR(15),thn_pembentukan YEAR NULL,
komoditas VARCHAR(150),luas_lahan DECIMAL(8,2),jml_kelompoktani INT,status_kepemilikan VARCHAR(30) NULL,ekspor BOOLEAN DEFAULT 0,
komoditas_ekspor VARCHAR(100),status VARCHAR(20) DEFAULT 'BARU DAFTAR',keterangan TEXT,id_kabkota INT,id_balai INT NULL,
FOREIGN KEY(id_kabkota) REFERENCES kab_kota(id_kabkota),FOREIGN KEY(id_balai) REFERENCES balai_pembina(id_balai));
CREATE TABLE bantuan_p4s(id_bantuan INT AUTO_INCREMENT PRIMARY KEY,jenis_bantuan VARCHAR(100),tahun YEAR,id_p4s INT,FOREIGN KEY(id_p4s) REFERENCES p4s(id_p4s));
CREATE TABLE kelas_p4s(id_kelas INT AUTO_INCREMENT PRIMARY KEY,nama_kelas VARCHAR(20),nilai_min DECIMAL(5,2),nilai_maks DECIMAL(5,2));
CREATE TABLE users(id_user INT AUTO_INCREMENT PRIMARY KEY,nama VARCHAR(100),email VARCHAR(100) UNIQUE,password VARCHAR(255),role VARCHAR(20));
CREATE TABLE penilaian(id_penilaian INT AUTO_INCREMENT PRIMARY KEY,tahun YEAR,jenis VARCHAR(30),total_skor DECIMAL(5,2),id_p4s INT,id_kelas INT NULL,id_user INT,
FOREIGN KEY(id_p4s) REFERENCES p4s(id_p4s),FOREIGN KEY(id_kelas) REFERENCES kelas_p4s(id_kelas),FOREIGN KEY(id_user) REFERENCES users(id_user));
CREATE TABLE kelompok_kriteria(id_kelompok INT PRIMARY KEY,nama_kelompok VARCHAR(100),bobot INT);
CREATE TABLE sub_kriteria(id_sub INT AUTO_INCREMENT PRIMARY KEY,nama_sub VARCHAR(100),urutan INT,id_kelompok INT,FOREIGN KEY(id_kelompok) REFERENCES kelompok_kriteria(id_kelompok));
CREATE TABLE detail_penilaian(id_penilaian INT,id_sub INT,skor DECIMAL(5,2),PRIMARY KEY(id_penilaian,id_sub),
FOREIGN KEY(id_penilaian) REFERENCES penilaian(id_penilaian),FOREIGN KEY(id_sub) REFERENCES sub_kriteria(id_sub));
INSERT INTO kab_kota(nama,jenis) VALUES('Bogor','Kabupaten'),('Sukabumi','Kabupaten'),('Bandung Barat','Kabupaten'),('Cianjur','Kabupaten'),('Garut','Kabupaten'),('Subang','Kabupaten');
INSERT INTO balai_pembina(nama_balai) VALUES('BBPP Lembang'),('BBPKH Cinagara');
INSERT INTO kelas_p4s(nama_kelas,nilai_min,nilai_maks) VALUES('PRATAMA',23,42.75),('MADYA',44.25,68),('UTAMA',69.5,94.75),('ADITAMA',96.25,100);
INSERT INTO kelompok_kriteria VALUES(1,'Sarana Prasarana',25),(2,'Kelembagaan',20),(3,'Penyelenggaraan Pelatihan',20),(4,'Ketenagaan',20),(5,'Pengembangan Usaha & Jejaring',15);
INSERT INTO sub_kriteria(nama_sub,urutan,id_kelompok) VALUES('Ruang Pelatihan',1,1),('Lahan Demplot',2,1),('Alat Peraga & Modul',3,1),('Legalitas Organisasi',4,2),('Struktur Pengurus & Tupoksi',5,2),('Kurikulum & Silabus',6,3),('Frekuensi Pelatihan Tahunan',7,3),('Instruktur Bersertifikat BNSP',8,4),('Tenaga Pendukung Teknis',9,4),('Kemitraan Usaha & Off-taker',10,5),('Jangkauan Pemasaran Produk',11,5);
