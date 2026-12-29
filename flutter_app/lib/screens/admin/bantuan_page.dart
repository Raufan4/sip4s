import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class BantuanPage extends StatefulWidget {
  const BantuanPage({super.key});
  @override
  State<BantuanPage> createState() => _BantuanPageState();
}

class _BantuanPageState extends State<BantuanPage> {
  final _jenis = TextEditingController();
  final _tahun = TextEditingController(text: '${DateTime.now().year}');
  Map<String, dynamic>? _d;
  int? _p4s;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _jenis.dispose();
    _tahun.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Api.instance.get('/admin/bantuan');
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

  Future<void> _simpan() async {
    if (_p4s == null) {
      showMsg(context, 'Pilih P4S terlebih dahulu', error: true);
      return;
    }
    try {
      await Api.instance.post('/admin/p4s/$_p4s/bantuan',
          {'jenis_bantuan': _jenis.text, 'tahun': _tahun.text});
      _jenis.clear();
      if (mounted) showMsg(context, 'Bantuan tersimpan');
      await _load();
    } on ApiException catch (e) {
      if (mounted) showMsg(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorBox(_error!, onRetry: _load);
    if (_d == null) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Data Bantuan',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.green)),
        const SizedBox(height: 12),
        SectionCard(
          child: Column(children: [
            Labeled(
                'P4S',
                DropdownButtonFormField<int>(
                  value: _p4s,
                  isExpanded: true,
                  items: [
                    for (final p in _d!['p4s'])
                      DropdownMenuItem<int>(
                          value: p['id_p4s'],
                          child: Text(p['nama_p4s'],
                              overflow: TextOverflow.ellipsis))
                  ],
                  onChanged: (v) => _p4s = v,
                )),
            Labeled('Jenis bantuan', TextField(controller: _jenis)),
            Labeled(
                'Tahun',
                TextField(
                    controller: _tahun, keyboardType: TextInputType.number)),
            SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _simpan, child: const Text('Tambah bantuan'))),
          ]),
        ),
        const SizedBox(height: 12),
        for (final b in _d!['data'])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SectionCard(
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b['nama_p4s'],
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${b['jenis_bantuan']} (${b['tahun']})',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted)),
                      ]),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.red),
                  onPressed: () async {
                    try {
                      await Api.instance
                          .delete('/admin/bantuan/${b['id_bantuan']}');
                      await _load();
                    } on ApiException catch (e) {
                      if (context.mounted) {
                        showMsg(context, e.message, error: true);
                      }
                    }
                  },
                ),
              ]),
            ),
          ),
        const AppFooter(),
      ]),
    );
  }
}
