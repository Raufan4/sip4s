import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class MasterPage extends StatefulWidget {
  const MasterPage({super.key});
  @override
  State<MasterPage> createState() => _MasterPageState();
}

class _MasterPageState extends State<MasterPage> {
  final _c = <String, TextEditingController>{};
  Map<String, dynamic>? _d;
  String _jenis = 'Kabupaten';
  String? _error;

  TextEditingController _t(String k) =>
      _c.putIfAbsent(k, TextEditingController.new);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Api.instance.get('/admin/master');
      for (final k in r['kelompok']) {
        _t('bobot${k['id_kelompok']}').text = '${(k['bobot'] as num).toInt()}';
      }
      for (final k in r['kelas']) {
        _t('min${k['id_kelas']}').text = '${k['nilai_min']}';
        _t('maks${k['id_kelas']}').text = '${k['nilai_maks']}';
      }
      if (mounted) {
        setState(() {
          _d = r;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _kirim(Future<dynamic> Function() aksi,
      [List<String> kosongkan = const []]) async {
    try {
      await aksi();
      for (final k in kosongkan) {
        _t(k).clear();
      }
      if (!mounted) return;
      showMsg(context, 'Tersimpan');
      await _load();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  Widget _f(String k, String label,
          {bool angka = false, bool rahasia = false}) =>
      Labeled(
          label,
          TextField(
              controller: _t(k),
              obscureText: rahasia,
              keyboardType: angka
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : null));

  Widget _kartu(String judul, List<Widget> isi, VoidCallback simpan) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SectionCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(judul, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            ...isi,
            SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: simpan, child: const Text('Simpan'))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorBox(_error!, onRetry: _load);
    if (_d == null) return const Center(child: CircularProgressIndicator());
    final kelompok = _d!['kelompok'] as List;
    final kelas = _d!['kelas'] as List;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Data Master dan Akun',
          style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.green)),
      const SizedBox(height: 12),
      _kartu(
          'Tambah kabupaten/kota',
          [
            _f('kab', 'Nama'),
            Labeled(
                'Jenis',
                DropdownButtonFormField<String>(
                  value: _jenis,
                  items: const [
                    DropdownMenuItem(
                        value: 'Kabupaten', child: Text('Kabupaten')),
                    DropdownMenuItem(value: 'Kota', child: Text('Kota'))
                  ],
                  onChanged: (v) => _jenis = v!,
                )),
          ],
          () => _kirim(
              () => Api.instance.post('/admin/master/kabkota',
                  {'nama': _t('kab').text, 'jenis': _jenis}),
              ['kab'])),
      _kartu(
          'Tambah balai pembina',
          [_f('balai', 'Nama balai')],
          () => _kirim(
              () => Api.instance
                  .post('/admin/master/balai', {'nama': _t('balai').text}),
              ['balai'])),
      _kartu(
          'Bobot kriteria (total 100)',
          [
            for (final k in kelompok)
              _f('bobot${k['id_kelompok']}', k['nama_kelompok'], angka: true),
          ],
          () => _kirim(() => Api.instance.put('/admin/master/bobot', {
                'bobot': {
                  for (final k in kelompok)
                    '${k['id_kelompok']}': _t('bobot${k['id_kelompok']}').text
                }
              }))),
      _kartu(
          'Rentang nilai kelas',
          [
            for (final k in kelas)
              Row(children: [
                Expanded(
                    child: _f('min${k['id_kelas']}', '${k['nama_kelas']} min',
                        angka: true)),
                const SizedBox(width: 8),
                Expanded(
                    child: _f('maks${k['id_kelas']}', '${k['nama_kelas']} maks',
                        angka: true)),
              ]),
          ],
          () => _kirim(() => Api.instance.put('/admin/master/kelas', {
                'kelas': [
                  for (final k in kelas)
                    {
                      'id_kelas': k['id_kelas'],
                      'nilai_min': _t('min${k['id_kelas']}').text,
                      'nilai_maks': _t('maks${k['id_kelas']}').text
                    }
                ]
              }))),
      _kartu(
          'Tambah akun admin',
          [
            _f('nama', 'Nama'),
            _f('email', 'Email'),
            _f('pw', 'Kata sandi', rahasia: true)
          ],
          () => _kirim(
              () => Api.instance.post('/admin/master/akun', {
                    'nama': _t('nama').text,
                    'email': _t('email').text,
                    'password': _t('pw').text
                  }),
              ['nama', 'email', 'pw'])),
      _kartu(
          'Ganti kata sandi saya',
          [_f('baru', 'Kata sandi baru', rahasia: true)],
          () => _kirim(
              () => Api.instance
                  .put('/admin/master/sandi', {'password': _t('baru').text}),
              ['baru'])),
      const AppFooter(),
    ]);
  }
}
