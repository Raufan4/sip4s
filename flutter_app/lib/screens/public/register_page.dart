import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'public_shell.dart';
import 'success_page.dart';

class RegisterPage extends StatefulWidget {
  final PublicController ctrl;
  const RegisterPage({required this.ctrl});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _c = {
    for (final k in [
      'nama_p4s',
      'komoditas',
      'luas_lahan',
      'jml_kelompoktani',
      'nama_ketua',
      'nik_ketua',
      'telepon',
      'alamat'
    ])
      k: TextEditingController()
  };
  List<dynamic> _kab = [];
  int? _kabSel;
  bool _agree = false, _busy = false;
  String? _error;
  Map<String, dynamic> _fieldErr = {};

  @override
  void initState() {
    super.initState();
    _loadKab();
  }

  Future<void> _loadKab() async {
    try {
      final r = await Api.instance.get('/public/kabkota');
      if (mounted) setState(() => _kab = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  String? _req(String? v, String m) =>
      (v == null || v.trim().isEmpty) ? m : null;

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _fieldErr = {};
    });
    if (!_form.currentState!.validate()) return;
    if (!_agree) {
      setState(
          () => _error = 'Centang pernyataan kebenaran data terlebih dahulu.');
      return;
    }
    setState(() => _busy = true);
    try {
      final body = {
        for (final e in _c.entries) e.key: e.value.text.trim(),
        'id_kabkota': _kabSel
      };
      final r = await Api.instance.post('/public/pendaftaran', body);
      if (!mounted) return;
      final act = await Navigator.push<String>(
          context,
          MaterialPageRoute(
              builder: (_) => SuccessPage(noReg: r['no_registrasi'])));
      for (final x in _c.values) {
        x.clear();
      }
      setState(() {
        _kabSel = null;
        _agree = false;
      });
      if (act == 'cek') widget.ctrl.go(2, no: r['no_registrasi']);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _f(String key, String label, String hint,
          {String? help,
          TextInputType? type,
          String? Function(String?)? validator,
          int? maxLength}) =>
      Labeled(
        label,
        TextFormField(
          controller: _c[key],
          keyboardType: type,
          maxLength: maxLength,
          decoration: InputDecoration(hintText: hint, counterText: ''),
          validator: validator ?? (v) => _req(v, '$label wajib diisi'),
        ),
        hint: help,
      );

  Widget _h(String t) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: Text(t,
          style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: AppColors.green)));

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: const [
          CircleAvatar(
              radius: 11,
              backgroundColor: AppColors.green,
              child: Text('1',
                  style: TextStyle(fontSize: 11, color: Colors.white))),
          SizedBox(width: 8),
          Text('LANGKAH 1 DARI 2',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.green)),
          SizedBox(width: 12),
          CircleAvatar(
              radius: 11,
              backgroundColor: AppColors.border,
              child: Text('2',
                  style: TextStyle(fontSize: 11, color: AppColors.muted))),
          SizedBox(width: 8),
          Text('KONFIRMASI',
              style: TextStyle(fontSize: 11, color: AppColors.muted)),
        ]),
        const SizedBox(height: 10),
        const Text('Pengisian Data Lembaga',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.green)),
        const SizedBox(height: 12),
        SectionCard(
          child: Form(
            key: _form,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _h('1. IDENTITAS KELEMBAGAAN'),
              _f('nama_p4s', 'Nama P4S *', 'Contoh: P4S Wana Lestari Mandiri'),
              _f('komoditas', 'Komoditas Unggulan *',
                  'Contoh: Madu Hutan, Kopi Organik, Silvopastura',
                  help: 'Boleh lebih dari satu, pisahkan dengan koma'),
              _f('luas_lahan', 'Luas Lahan (Hektare) *', 'Contoh: 3.5',
                  type: const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) =>
                      double.tryParse((v ?? '').replaceAll(',', '.')) == null
                          ? 'Isi dengan angka, contoh 3.5'
                          : null),
              _f('jml_kelompoktani', 'Jumlah Poktan Binaan *', 'Contoh: 12',
                  type: TextInputType.number,
                  validator: (v) => int.tryParse(v ?? '') == null
                      ? 'Isi dengan bilangan bulat'
                      : null),
              _h('2. PENANGGUNG JAWAB P4S'),
              _f('nama_ketua', 'Nama Ketua *', 'Nama lengkap ketua'),
              _f('nik_ketua', 'NIK Ketua *', '16 digit NIK',
                  type: TextInputType.number,
                  maxLength: 16,
                  validator: (v) => RegExp(r'^\d{16}$').hasMatch(v ?? '')
                      ? null
                      : 'NIK harus 16 digit angka'),
              _f('telepon', 'Nomor Telepon / WhatsApp *', '08xxxxxxxxxx',
                  type: TextInputType.phone,
                  validator: (v) => RegExp(r'^08\d{8,12}$').hasMatch(v ?? '')
                      ? null
                      : 'Format 08xxxxxxxxxx'),
              _h('3. DOMISILI & LOKASI SENTRA'),
              Labeled(
                'Kabupaten / Kota *',
                DropdownButtonFormField<int>(
                  initialValue: _kabSel,
                  isExpanded: true,
                  decoration: const InputDecoration(
                      hintText: 'Pilih Kabupaten / Kota...'),
                  items: [
                    for (final k in _kab)
                      DropdownMenuItem<int>(
                          value: k['id_kabkota'],
                          child:
                              Text(k['nama'], overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() => _kabSel = v),
                  validator: (v) => v == null ? 'Pilih Kabupaten / Kota' : null,
                ),
              ),
              _f('alamat', 'Alamat Lengkap *',
                  'Jalan, Desa/Kelurahan, Kecamatan',
                  help: 'Jalan, desa/kelurahan, kecamatan'),
              CheckboxListTile(
                value: _agree,
                onChanged: (v) => setState(() => _agree = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                    'Saya menyatakan bahwa data kelembagaan yang diisi adalah benar, sah, dan dapat dipertanggungjawabkan untuk keperluan verifikasi P4S.',
                    style: TextStyle(fontSize: 12)),
              ),
              if (_error != null)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.all(10),
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: const Color(0xFFFBE0E0),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(_error!,
                      style:
                          const TextStyle(color: AppColors.red, fontSize: 12)),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Kirim Pendaftaran'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                      onPressed: () => widget.ctrl.go(0),
                      child: const Text('Kembali ke Pendaftaran Publik'))),
            ]),
          ),
        ),
        const AppFooter(),
      ]);
}
