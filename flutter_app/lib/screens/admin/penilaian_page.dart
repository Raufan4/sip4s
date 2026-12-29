import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../services/format.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

double _r2(double n) => (n * 100).round() / 100;

/// Tab Penilaian: pilih P4S yang akan dinilai.
class PenilaianPage extends StatefulWidget {
  const PenilaianPage({super.key});
  @override
  State<PenilaianPage> createState() => _PenilaianPageState();
}

class _PenilaianPageState extends State<PenilaianPage> {
  final _q = TextEditingController();
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;
  Timer? _deb;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _deb?.cancel();
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('/admin/p4s', query: {'limit': 30, 'search': _q.text.trim()});
      setState(() => _items = r['data']);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Penilaian & Laporan P4S', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.green)),
        const Text('Pilih P4S untuk mengisi instrumen penilaian klasifikasi kelembagaan.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
        const SizedBox(height: 12),
        TextField(
          controller: _q,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari nama P4S, ketua, atau kabupaten...'),
          onChanged: (_) {
            _deb?.cancel();
            _deb = Timer(const Duration(milliseconds: 450), _load);
          },
        ),
        const SizedBox(height: 12),
        if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (_error != null) ErrorBox(_error!, onRetry: _load),
        for (final p in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => PenilaianFormPage(idP4s: p['id_p4s'])));
                _load();
              },
              child: SectionCard(
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p['nama_p4s'], style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(p['kabupaten'], style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, children: [statusPill(p['status']), kelasPill(p['kelas'])]),
                    ]),
                  ),
                  const Text('Nilai', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700)),
                  const Icon(Icons.chevron_right, color: AppColors.green),
                ]),
              ),
            ),
          ),
        const AppFooter(),
      ]);
}

/// Formulir Penilaian Klasifikasi (proses 3.1 - 3.4)
class PenilaianFormPage extends StatefulWidget {
  final int idP4s;
  const PenilaianFormPage({required this.idP4s});
  @override
  State<PenilaianFormPage> createState() => _PenilaianFormPageState();
}

class _PenilaianFormPageState extends State<PenilaianFormPage> {
  Map<String, dynamic>? _d;
  final _c = <int, TextEditingController>{};
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Api.instance.get('/admin/penilaian/p4s/${widget.idP4s}');
      for (final k in d['kelompok']) {
        for (final s in k['subs']) {
          _c[s['id_sub']] = TextEditingController(text: s['skor'] == null ? '' : (s['skor'] as num).toStringAsFixed(0))..addListener(() => setState(() {}));
        }
      }
      if (mounted) setState(() => _d = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  double _val(int id) => (double.tryParse(_c[id]!.text.replaceAll(',', '.')) ?? 0).clamp(0, 100).toDouble();

  double _poin(Map k) {
    final subs = k['subs'] as List;
    if (subs.isEmpty) return 0;
    final avg = subs.map((s) => _val(s['id_sub'])).reduce((a, b) => a + b) / subs.length;
    return _r2(avg * (k['bobot'] as num) / 100);
  }

  double get _total => _r2((_d!['kelompok'] as List).fold<double>(0, (a, k) => a + _poin(k)));

  // Aturan celah rentang: kelas tertinggi dengan nilai_min <= total (sama dengan server)
  String? get _kelas {
    final list = (_d!['kelas'] as List).where((k) => (k['nilai_min'] as num) <= _total).toList()..sort((a, b) => (b['nilai_min'] as num).compareTo(a['nilai_min'] as num));
    return list.isEmpty ? null : list.first['nama_kelas'];
  }

  Future<void> _save() async {
    final skor = <Map<String, dynamic>>[];
    for (final k in _d!['kelompok']) {
      for (final s in k['subs']) {
        final v = double.tryParse(_c[s['id_sub']]!.text.replaceAll(',', '.'));
        if (v == null || v < 0 || v > 100) {
          setState(() => _error = 'Skor "${s['nama_sub']}" harus berupa angka 0 sampai 100.');
          return;
        }
        skor.add({'id_sub': s['id_sub'], 'skor': v});
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await Api.instance.post('/admin/penilaian', {'id_p4s': widget.idP4s, 'skor': skor});
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Penilaian tersimpan'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Total skor: ${fmtDesimal(r['total_skor'])} / 100', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Row(children: [const Text('Kelas: '), kelasPill(r['kelas'])]),
          ]),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Scaffold(
      appBar: AppBar(title: const Text('Formulir Penilaian')),
      body: d == null
          ? (_error != null ? ErrorBox(_error!) : const Center(child: CircularProgressIndicator()))
          : ListView(padding: const EdgeInsets.all(16), children: [
              Text(d['p4s']['nama_p4s'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.green)),
              Text('No. Reg: ${d['p4s']['no_registrasi'] ?? '-'}  |  ${d['p4s']['kabupaten']}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 4),
              const Text('Standar Instrumen Akreditasi Badan Penyuluhan dan Pengembangan SDM Pertanian', style: TextStyle(fontSize: 11, color: AppColors.muted)),
              const SizedBox(height: 12),
              for (var i = 0; i < d['kelompok'].length; i++) _kelompok(i + 1, d['kelompok'][i]),
              const SizedBox(height: 4),
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 12))),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFE3EFE5), borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('TOTAL SKOR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.muted)),
                      Text.rich(TextSpan(children: [
                        TextSpan(text: fmtDesimal(_total), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.green)),
                        const TextSpan(text: ' / 100', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      ])),
                    ]),
                  ),
                  Column(children: [const Text('KELAS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.muted)), const SizedBox(height: 4), kelasPill(_kelas)]),
                ]),
              ),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _save, child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Simpan'))),
              const AppFooter(),
            ]),
    );
  }

  Widget _kelompok(int no, Map k) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SectionCard(
          padding: EdgeInsets.zero,
          child: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(color: Color(0xFFE9F1EB), borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$no. ${k['nama_kelompok']} (Bobot ${fmtDesimal(k['bobot'], 0)}%)', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.green)),
                Text('Maks. ${fmtDesimal(k['bobot'], 0)} Poin  |  Perolehan ${fmtDesimal(_poin(k))}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
              ]),
            ),
            for (final s in k['subs'])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(children: [
                  Expanded(child: Text('${s['nama_sub']} (skor 0-100)', style: const TextStyle(fontSize: 13))),
                  SizedBox(
                    width: 72,
                    child: TextField(
                      controller: _c[s['id_sub']],
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(isDense: true, hintText: '0'),
                    ),
                  ),
                ]),
              ),
            const SizedBox(height: 6),
          ]),
        ),
      );
}
