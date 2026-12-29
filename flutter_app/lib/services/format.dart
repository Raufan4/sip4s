const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

DateTime? _parse(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

/// 02 Mei 2025
String fmtTanggal(dynamic v) {
  final d = _parse(v);
  if (d == null) return '-';
  return '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month - 1]} ${d.year}';
}

/// 02 Mei 2025, 14:30 WIB
String fmtWaktu(dynamic v) {
  final d = _parse(v);
  if (d == null) return '-';
  return '${fmtTanggal(v)}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} WIB';
}

/// 1.248
String fmtRibu(num n) {
  final s = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// 88,37
String fmtDesimal(num n, [int d = 2]) => n.toStringAsFixed(d).replaceAll('.', ',');
