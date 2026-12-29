import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api.dart';
import '../../services/auth_provider.dart';
import '../../services/export.dart';
import '../../services/format.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'admin_shell.dart';
import 'p4s_detail_page.dart';
import 'p4s_form_page.dart';

class P4sListPage extends StatefulWidget {
  final AdminController ctrl;
  const P4sListPage({required this.ctrl, super.key});
  @override
  State<P4sListPage> createState() => _P4sListPageState();
}

class _P4sListPageState extends State<P4sListPage> {
  final _items = <dynamic>[];
  final _search = TextEditingController();
  String? _status, _kelas;
  int _page = 1, _pages = 1, _total = 0;
  bool _loading = false;
  String? _error;
  Timer? _deb;

  @override
  void initState() {
    super.initState();
    _status = widget.ctrl.statusFilter;
    _load(reset: true);
  }

  @override
  void dispose() {
    _deb?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      _page = 1;
      _items.clear();
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('/admin/p4s', query: {
        'page': _page,
        'limit': 10,
        'search': _search.text.trim(),
        'status': _status,
        'kelas': _kelas
      });
      setState(() {
        _items.addAll(r['data']);
        _pages = r['pages'];
        _total = r['total'];
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _drop(String hint, String? value, List<String> opts,
          ValueChanged<String?> on) =>
      DropdownButtonFormField<String?>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            hintText: hint),
        items: [
          DropdownMenuItem<String?>(value: null, child: Text(hint)),
          for (final o in opts)
            DropdownMenuItem<String?>(value: o, child: Text(o))
        ],
        onChanged: on,
      );

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          const Expanded(
              child: Text('Data P4S',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.green))),
          if (isAdmin)
            OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                onPressed: () => exportExcel(context),
                child: const Text('Ekspor Data')),
        ]),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Tambah P4S Baru'),
            onPressed: () async {
              final ok = await Navigator.push<bool>(context,
                  MaterialPageRoute(builder: (_) => const P4sFormPage()));
              if (ok == true) _load(reset: true);
            },
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _search,
          decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cari nama P4S, ketua, atau kabupaten...'),
          onChanged: (_) {
            _deb?.cancel();
            _deb = Timer(
                const Duration(milliseconds: 450), () => _load(reset: true));
          },
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _drop('Semua Status', _status,
                  ['AKTIF', 'BARU DAFTAR', 'TIDAK AKTIF'], (v) {
            _status = v;
            _load(reset: true);
          })),
          const SizedBox(width: 8),
          Expanded(
              child: _drop('Semua Kelas', _kelas,
                  ['Pratama', 'Madya', 'Utama', 'Aditama'], (v) {
            _kelas = v;
            _load(reset: true);
          })),
        ]),
        const SizedBox(height: 12),
        if (_error != null)
          ErrorBox(_error!, onRetry: () => _load(reset: true)),
        if (!_loading && _error == null && _items.isEmpty)
          const SectionCard(
              child:
                  Text('Tidak ada data P4S yang cocok dengan pencarian Anda.')),
        for (final p in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () async {
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => P4sDetailPage(id: p['id_p4s'])));
                _load(reset: true);
              },
              child: SectionCard(
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p['nama_p4s'],
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(p['kabupaten'],
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.muted)),
                          const SizedBox(height: 6),
                          Wrap(spacing: 6, children: [
                            statusPill(p['status']),
                            if (p['kelas'] != null) kelasPill(p['kelas'])
                          ]),
                        ]),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ]),
              ),
            ),
          ),
        if (_loading)
          const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator())),
        if (!_loading && _page < _pages)
          OutlinedButton(
              onPressed: () {
                _page++;
                _load();
              },
              child: const Text('Muat lebih banyak')),
        const SizedBox(height: 8),
        Center(
            child: Text(
                'Menampilkan ${_items.length} dari ${fmtRibu(_total)} lembaga',
                style: const TextStyle(fontSize: 11, color: AppColors.muted))),
        const AppFooter(),
      ]),
    );
  }
}
