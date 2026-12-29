import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Tambah P4S Baru (id == null) atau Perbarui Data (id != null).
class P4sFormPage extends StatefulWidget {
  final int? id;
  const P4sFormPage({this.id});
  @override
  State<P4sFormPage> createState() => _P4sFormPageState();
}

class _P4sFormPageState extends State<P4sFormPage> {
  final _form = GlobalKey<FormState>();
  static const _keys = [
    'nama_p4s',
    'komoditas',
    'luas_lahan',
    'jml_kelompoktani',
    'nama_ketua',
    'nik_ketua',
    'telepon',
    'alamat',
    'thn_pembentukan',
    'komoditas_ekspor',
    'keterangan'
  ];
  final _c = {for (final k in _keys) k: TextEditingController()};
  Map<String, dynamic> _master = {};
  int? _kab, _balai;
  String? _milik, _status;
  bool _ekspor = false, _ready = false, _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _master = await Api.instance.get('/admin/master');
      if (widget.id != null) {
        final p = await Api.instance.get('/admin/p4s/${widget.id}/edit');
        for (final k in _keys) {
          _c[k]!.text = p[k]?.toString() ?? '';
        }
        _kab = p['id_kabkota'];
        _balai = p['id_balai'];
        _milik = p['status_kepemilikan'];
        _status = p['status'];
        _ekspor = p['ekspor'] == 1;
      }
      if (mounted) setState(() => _ready = true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final body = {
      for (final k in _keys) k: _c[k]!.text.trim(),
      'id_kabkota': _kab,
      'id_balai': _balai,
      'status_kepemilikan': _milik,
      'ekspor': _ekspor,
      if (_status != null) 'status': _status,
    };
    try {
      if (widget.id == null) {
        await Api.instance.post('/admin/p4s', body);
      } else {
        await Api.instance.put('/admin/p4s/${widget.id}', body);
      }
      if (mounted) {
        showMsg(context, 'Data P4S tersimpan');
        Navigator.pop(context, true);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _f(String k, String label,
          {TextInputType? type,
          bool required = true,
          String? Function(String?)? v,
          int lines = 1,
          int? maxLen}) =>
      Labeled(
        label + (required ? ' *' : ''),
        TextFormField(
          controller: _c[k],
          keyboardType: type,
          maxLines: lines,
          maxLength: maxLen,
          decoration: const InputDecoration(counterText: ''),
          validator: v ??
              (required
                  ? (x) => (x == null || x.trim().isEmpty)
                      ? '$label wajib diisi'
                      : null
                  : null),
        ),
      );

  Widget _dd<T>(String label, T? value, List<DropdownMenuItem<T>> items,
          ValueChanged<T?> on,
          {bool required = false}) =>
      Labeled(
        label + (required ? ' *' : ''),
        DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            items: items,
            onChanged: on,
            validator:
                required ? (x) => x == null ? 'Wajib dipilih' : null : null),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(
                widget.id == null ? 'Tambah P4S Baru' : 'Perbarui Data P4S')),
        body: !_ready
            ? (_error != null
                ? ErrorBox(_error!, onRetry: () {
                    setState(() => _error = null);
                    _init();
                  })
                : const Center(child: CircularProgressIndicator()))
            : Form(
                key: _form,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  SectionCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _f('nama_p4s', 'Nama P4S'),
                          _f('komoditas', 'Komoditas Unggulan'),
                          _f('luas_lahan', 'Luas Lahan (Hektare)',
                              type: const TextInputType.numberWithOptions(
                                  decimal: true),
                              v: (x) => double.tryParse(
                                          (x ?? '').replaceAll(',', '.')) ==
                                      null
                                  ? 'Isi dengan angka'
                                  : null),
                          _f('jml_kelompoktani', 'Jumlah Poktan Binaan',
                              type: TextInputType.number,
                              v: (x) => int.tryParse(x ?? '') == null
                                  ? 'Isi dengan bilangan bulat'
                                  : null),
                          _f('nama_ketua', 'Nama Ketua'),
                          _f('nik_ketua', 'NIK Ketua',
                              type: TextInputType.number,
                              maxLen: 16,
                              v: (x) => RegExp(r'^\d{16}$').hasMatch(x ?? '')
                                  ? null
                                  : 'NIK harus 16 digit'),
                          _f('telepon', 'Nomor Telepon / WhatsApp',
                              type: TextInputType.phone,
                              v: (x) =>
                                  RegExp(r'^08\d{8,12}$').hasMatch(x ?? '')
                                      ? null
                                      : 'Format 08xxxxxxxxxx'),
                          _dd<int>(
                              'Kabupaten / Kota',
                              _kab,
                              [
                                for (final k in _master['kabkota'])
                                  DropdownMenuItem(
                                      value: k['id_kabkota'] as int,
                                      child: Text(k['nama'],
                                          overflow: TextOverflow.ellipsis))
                              ],
                              (v) => setState(() => _kab = v),
                              required: true),
                          _f('alamat', 'Alamat Lengkap', lines: 2),
                          const Divider(height: 28),
                          const Text('Dilengkapi petugas',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.green)),
                          const SizedBox(height: 12),
                          _f('thn_pembentukan', 'Tahun Pembentukan',
                              type: TextInputType.number,
                              required: false,
                              maxLen: 4,
                              v: (x) => (x == null ||
                                      x.isEmpty ||
                                      RegExp(r'^(19|20)\d{2}$').hasMatch(x))
                                  ? null
                                  : 'Tahun tidak valid'),
                          _dd<int?>(
                              'Balai Pembina',
                              _balai,
                              [
                                const DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text('- Belum ditentukan -')),
                                for (final b in _master['balai'])
                                  DropdownMenuItem<int?>(
                                      value: b['id_balai'] as int,
                                      child: Text(b['nama_balai']))
                              ],
                              (v) => setState(() => _balai = v)),
                          _dd<String?>(
                              'Status Kepemilikan Lahan',
                              _milik,
                              const [
                                DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('- Belum ditentukan -')),
                                DropdownMenuItem<String?>(
                                    value: 'Milik Sendiri',
                                    child: Text('Milik Sendiri')),
                                DropdownMenuItem<String?>(
                                    value: 'Sewa', child: Text('Sewa')),
                                DropdownMenuItem<String?>(
                                    value: 'Pinjam Pakai',
                                    child: Text('Pinjam Pakai'))
                              ],
                              (v) => setState(() => _milik = v)),
                          SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Mengekspor komoditas'),
                              value: _ekspor,
                              onChanged: (v) => setState(() => _ekspor = v),
                              activeThumbColor: AppColors.green),
                          if (_ekspor)
                            _f('komoditas_ekspor', 'Komoditas Ekspor',
                                required: false),
                          if (widget.id != null)
                            _dd<String>(
                                'Status',
                                _status,
                                const [
                                  DropdownMenuItem(
                                      value: 'BARU DAFTAR',
                                      child: Text('BARU DAFTAR')),
                                  DropdownMenuItem(
                                      value: 'AKTIF', child: Text('AKTIF')),
                                  DropdownMenuItem(
                                      value: 'TIDAK AKTIF',
                                      child: Text('TIDAK AKTIF'))
                                ],
                                (v) => setState(() => _status = v)),
                          _f('keterangan', 'Keterangan',
                              required: false, lines: 2),
                          if (_error != null)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(_error!,
                                    style: const TextStyle(
                                        color: AppColors.red, fontSize: 12))),
                          SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                  onPressed: _busy ? null : _save,
                                  child: _busy
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white))
                                      : const Text('Simpan'))),
                        ]),
                  ),
                  const AppFooter(),
                ]),
              ),
      );
}
