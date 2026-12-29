import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../services/format.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'p4s_form_page.dart';
import 'penilaian_page.dart';

class P4sDetailPage extends StatefulWidget {
  final int id;
  const P4sDetailPage({required this.id});
  @override
  State<P4sDetailPage> createState() => _P4sDetailPageState();
}

class _P4sDetailPageState extends State<P4sDetailPage> {
  late Future<dynamic> _f;
  String? _nik;
  @override
  void initState() {
    super.initState();
    _f = Api.instance.get('/admin/p4s/${widget.id}');
  }

  void _reload() => setState(() {
        _nik = null;
        _f = Api.instance.get('/admin/p4s/${widget.id}');
      });

  Future<void> _showNik() async {
    try {
      final r = await Api.instance.get('/admin/p4s/${widget.id}/nik');
      setState(() => _nik = r['nik_ketua']);
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  Future<void> _verifikasi(String aksi) async {
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(aksi == 'setujui' ? 'Setujui P4S ini?' : 'Tolak P4S ini?'),
        content: aksi == 'tolak'
            ? TextField(controller: ctl, maxLines: 2, decoration: const InputDecoration(hintText: 'Alasan penolakan (opsional)'))
            : const Text('Status P4S akan menjadi AKTIF dan TERVERIFIKASI.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: aksi == 'tolak' ? AppColors.red : AppColors.green, minimumSize: const Size(80, 40)),
              onPressed: () => Navigator.pop(c, true),
              child: Text(aksi == 'setujui' ? 'Setujui' : 'Tolak')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.instance.post('/admin/p4s/${widget.id}/verifikasi', {'aksi': aksi, 'keterangan': ctl.text.trim()});
      if (mounted) showMsg(context, aksi == 'setujui' ? 'P4S disetujui' : 'P4S ditolak');
      _reload();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  Future<void> _tambahBantuan() async {
    final jenis = TextEditingController(), tahun = TextEditingController(text: DateTime.now().year.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Tambah Bantuan'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: jenis, decoration: const InputDecoration(hintText: 'Jenis bantuan')),
          const SizedBox(height: 10),
          TextField(controller: tahun, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(hintText: 'Tahun')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan'))],
      ),
    );
    if (ok != true) return;
    try {
      await Api.instance.post('/admin/p4s/${widget.id}/bantuan', {'jenis_bantuan': jenis.text, 'tahun': tahun.text});
      _reload();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  Widget _row(String l, Widget v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 120, child: Text(l.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.muted, letterSpacing: .3))),
          Expanded(child: v),
        ]),
      );
  Widget _t(String? s) => Text(s == null || s.isEmpty ? '-' : s, style: const TextStyle(fontSize: 13));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detail P4S')),
        body: FutureBuilder(
          future: _f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return ErrorBox(s.error.toString(), onRetry: _reload);
            final p = s.data as Map<String, dynamic>;
            final List bantuan = p['bantuan'];
            return ListView(padding: const EdgeInsets.all(16), children: [
              Text(p['nama_p4s'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green)),
              const SizedBox(height: 4),
              Text('Pembaruan: ${fmtTanggal(p['updated_at'])}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, children: [statusPill(p['status_verifikasi']), statusPill(p['status']), kelasPill(p['kelas'])]),
              const SizedBox(height: 12),
              SectionCard(
                child: Column(children: [
                  _row('No. Registrasi', _t(p['no_registrasi'])),
                  _row('Balai Pembina', _t(p['nama_balai'])),
                  _row('Nama Lembaga', _t(p['nama_p4s'])),
                  _row('Tahun Pembentukan', _t(p['thn_pembentukan']?.toString())),
                  _row('Nama Ketua', _t(p['nama_ketua'])),
                  _row('NIK Ketua', Row(children: [
                    Text(_nik ?? p['nik_ketua'], style: const TextStyle(fontSize: 13)),
                    if (_nik == null) TextButton(style: TextButton.styleFrom(minimumSize: const Size(0, 24), padding: const EdgeInsets.symmetric(horizontal: 8)), onPressed: _showNik, child: const Text('Tampilkan', style: TextStyle(fontWeight: FontWeight.w700))),
                  ])),
                  _row('Telepon', _t(p['telepon'])),
                  _row('Luas Lahan', _t('${fmtDesimal(p['luas_lahan'], 1)} Hektar${p['status_kepemilikan'] != null ? ' (${p['status_kepemilikan']})' : ''}')),
                  _row('Komoditas', _t(p['komoditas'])),
                  _row('Ekspor', _t(p['ekspor'] == 1 ? 'Ya - ${p['komoditas_ekspor'] ?? ''}' : 'Tidak')),
                  _row('Alamat', _t('${p['alamat']}, ${p['kabupaten']}')),
                  _row('Kelompok Tani Binaan', _t('${p['jml_kelompoktani']} Kelompok')),
                  _row('Tgl. Daftar', _t(fmtTanggal(p['tgl_daftar']))),
                  if (p['keterangan'] != null) _row('Keterangan', _t(p['keterangan'])),
                ]),
              ),
              const SizedBox(height: 12),
              SectionCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Expanded(child: Text('Bantuan Diterima', style: TextStyle(fontWeight: FontWeight.w800))),
                    TextButton(onPressed: _tambahBantuan, child: const Text('+ Tambah')),
                  ]),
                  if (bantuan.isEmpty) const Text('Belum ada catatan bantuan.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  for (final b in bantuan)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(b['jenis_bantuan']),
                      subtitle: Text('Tahun ${b['tahun']}'),
                      trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.red),
                          onPressed: () async {
                            await Api.instance.delete('/admin/bantuan/${b['id_bantuan']}');
                            _reload();
                          }),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: () async {
                          final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => P4sFormPage(id: widget.id)));
                          if (ok == true) _reload();
                        },
                        child: const Text('Perbarui Data'))),
                const SizedBox(width: 8),
                Expanded(
                    child: OutlinedButton(
                        onPressed: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => PenilaianFormPage(idP4s: widget.id)));
                          _reload();
                        },
                        child: const Text('Nilai P4S'))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, side: const BorderSide(color: AppColors.red)), onPressed: () => _verifikasi('tolak'), child: const Text('Tolak'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: () => _verifikasi('setujui'), child: const Text('Setujui'))),
              ]),
              const AppFooter(),
            ]);
          },
        ),
      );
}
