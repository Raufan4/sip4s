import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../services/format.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'public_shell.dart';

class CheckStatusPage extends StatefulWidget {
  final PublicController ctrl;
  const CheckStatusPage({required this.ctrl});
  @override
  State<CheckStatusPage> createState() => _CheckStatusPageState();
}

class _CheckStatusPageState extends State<CheckStatusPage> {
  final _no = TextEditingController();
  Map<String, dynamic>? _res;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.ctrl.addListener(_onCtrl);
  }

  void _onCtrl() {
    final p = widget.ctrl.prefillNo;
    if (p != null && widget.ctrl.tab == 2) {
      widget.ctrl.prefillNo = null;
      _no.text = p;
      _search();
    }
  }

  @override
  void dispose() {
    widget.ctrl.removeListener(_onCtrl);
    _no.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final v = _no.text.trim().toUpperCase();
    if (v.isEmpty) {
      setState(() => _error = 'Masukkan nomor registrasi');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _res = null;
    });
    try {
      final r =
          await Api.instance.get('/public/status/${Uri.encodeComponent(v)}');
      setState(() => _res = r);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        Align(
            alignment: Alignment.centerLeft,
            child: const Pill('REGISTRASI MANDIRI PEMOHON', Color(0xFFDDF0E2),
                AppColors.green)),
        const SizedBox(height: 10),
        const Text('Cek Status Pendaftaran P4S',
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.green)),
        const SizedBox(height: 4),
        const Text(
            'Masukkan nomor registrasi pendaftaran untuk melihat status verifikasi dan klasifikasi lembaga.',
            style: TextStyle(color: AppColors.muted, fontSize: 13)),
        const SizedBox(height: 14),
        SectionCard(
          child: Column(children: [
            Labeled(
                'Nomor Registrasi',
                TextField(
                    controller: _no,
                    textCapitalization: TextCapitalization.characters,
                    onSubmitted: (_) => _search(),
                    decoration:
                        const InputDecoration(hintText: 'REG-2025-0104')),
                hint: 'Format: REG-YYYY-XXXX'),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: _busy ? null : _search,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Cek Status')),
            ),
          ]),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFFFBE0E0),
                borderRadius: BorderRadius.circular(8)),
            child: Text(_error!,
                style: const TextStyle(color: AppColors.red, fontSize: 13)),
          ),
        ],
        if (_res != null) ...[const SizedBox(height: 12), _hasil(_res!)],
        const SizedBox(height: 12),
        const NoticeBox('Alur Verifikasi Kelembagaan P4S.',
            'Penetapan klasifikasi kelembagaan (Pratama, Madya, Utama) diterbitkan setelah instrumen penilaian kelembagaan selesai divalidasi oleh penilai pusat dan daerah. Jika berkas memerlukan perbaikan data, konfirmasi akan dikirimkan ke alamat surel ketua lembaga terdaftar.'),
        const AppFooter(),
      ]);

  Widget _hasil(Map<String, dynamic> r) => SectionCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Hasil Penelusuran Berkas',
              style: TextStyle(fontWeight: FontWeight.w800)),
          Text('Terakhir Diperbarui: ${fmtWaktu(r['updated_at'])}',
              style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          const Divider(height: 24),
          Text(r['nama_p4s'],
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          Text('${r['no_registrasi']}  |  ${r['lokasi']}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            statusPill(r['status']),
            if (r['kelas'] != null) kelasPill(r['kelas'])
          ]),
          const SizedBox(height: 14),
          for (final t in r['tahap'])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Icon(
                    t['selesai']
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: t['selesai'] ? AppColors.green : AppColors.border,
                    size: 22),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(t['label'],
                        style: TextStyle(
                            fontSize: 13,
                            color: t['selesai']
                                ? AppColors.text
                                : AppColors.muted))),
              ]),
            ),
          if (r['catatan'] != null) ...[
            const SizedBox(height: 8),
            Text('Catatan petugas: ${r['catatan']}',
                style: const TextStyle(color: AppColors.red, fontSize: 12))
          ],
        ]),
      );
}
