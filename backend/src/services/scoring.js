// Proses 3.3: hitung poin per kelompok, total skor, dan kelas.
const r2 = (n) => Math.round((n + Number.EPSILON) * 100) / 100;

// kelompok: [{id_kelompok,bobot,subs:[{id_sub}]}], skorMap: {id_sub: skor}
function hitungSkor(kelompok, skorMap) {
  let total = 0;
  const perKelompok = kelompok.map((k) => {
    const vals = k.subs.map((s) => Number(skorMap[s.id_sub] ?? 0));
    const rata = vals.length ? vals.reduce((a, b) => a + b, 0) / vals.length : 0;
    const poin = r2((rata * k.bobot) / 100);
    total += poin;
    return { id_kelompok: k.id_kelompok, rata: r2(rata), poin };
  });
  return { total: r2(total), perKelompok };
}

// Rentang kelas pada Tabel 10 punya celah (mis. 42,75 - 44,25).
// Aturan yang dipakai: kelas tertinggi yang nilai_min-nya <= total skor.
// Skor di bawah nilai_min terendah (23) = belum terklasifikasi (null).
function tentukanKelas(kelasList, total) {
  const ok = kelasList.filter((k) => Number(k.nilai_min) <= total)
    .sort((a, b) => Number(b.nilai_min) - Number(a.nilai_min));
  return ok[0] || null;
}
module.exports = { hitungSkor, tentukanKelas, r2 };
