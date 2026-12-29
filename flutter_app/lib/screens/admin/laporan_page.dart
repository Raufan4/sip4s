import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api.dart';
import '../../services/auth_provider.dart';
import '../../services/export.dart';
import '../../services/format.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});
  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  List<dynamic> _kab = [];
  int? _kabSel;
  String? _kelas;
  bool _all = false, _loading = true;
  Map<String, dynamic>? _d;
  String? _error;

  @override
  void initState() {
    super.initState();
    Api.instance.get('/admin/master').then((m) {
      if (mounted) setState(() => _kab = m['kabkota']);
    }).catchError((_) {});
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('/admin/laporan/rekap',
          query: {'kabkota': _kabSel, 'kelas': _kelas, 'limit': _all ? 0 : 5});
      setState(() => _d = r);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final rows = (_d?['rows'] as List?) ?? [];
    final total = _d?['total'] as Map?;
    DataColumn col(String t, {bool num = true}) => DataColumn(
        label: Text(t,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        numeric: num);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Expanded(
              child: Text('Laporan Rekapitulasi',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.green))),
          if (isAdmin)
            const Pill('ADMIN KHUSUS', Color(0xFFE5E8E6), Color(0xFF59635D)),
        ]),
        const Text('Matriks agregasi klasifikasi P4S tingkat kabupaten',
            style: TextStyle(fontSize: 12, color: AppColors.muted)),
        if (_d != null)
          Text('Pembaruan data: ${fmtWaktu(_d!['diperbarui'])}',
              style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: isAdmin
              ? FilledButton.icon(
                  icon: const Icon(Icons.download),
                  onPressed: () => exportExcel(context),
                  label: const Text('Unduh Excel'))
              : const NoticeBox('Unduh Excel:',
                  'hanya dapat dilakukan oleh akun dengan peran admin.'),
        ),
        const SizedBox(height: 12),
        Labeled(
            'Wilayah Kabupaten / Kota',
            DropdownButtonFormField<int?>(
              initialValue: _kabSel,
              isExpanded: true,
              items: [
                const DropdownMenuItem<int?>(
                    value: null, child: Text('Semua Kabupaten / Kota')),
                for (final k in _kab)
                  DropdownMenuItem<int?>(
                      value: k['id_kabkota'] as int,
                      child: Text(k['nama'], overflow: TextOverflow.ellipsis))
              ],
              onChanged: (v) {
                _kabSel = v;
                _load();
              },
            )),
        Labeled(
            'Kategori Klasifikasi',
            DropdownButtonFormField<String?>(
              value: _kelas,
              isExpanded: true,
              items: const [
                DropdownMenuItem<String?>(
                    value: null,
                    child:
                        Text('Semua Kelas (Pratama, Madya, Utama, Aditama)')),
                DropdownMenuItem<String?>(
                    value: 'Pratama', child: Text('Pratama')),
                DropdownMenuItem<String?>(value: 'Madya', child: Text('Madya')),
                DropdownMenuItem<String?>(value: 'Utama', child: Text('Utama')),
                DropdownMenuItem<String?>(
                    value: 'Aditama', child: Text('Aditama')),
              ],
              onChanged: (v) {
                _kelas = v;
                _load();
              },
            )),
        if (_loading)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator())),
        if (_error != null) ErrorBox(_error!, onRetry: _load),
        if (!_loading && _d != null)
          SectionCard(
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                headingRowColor:
                    WidgetStateProperty.all(const Color(0xFFE9F1EB)),
                columns: [
                  col('NO'),
                  col('KABUPATEN / KOTA', num: false),
                  col('JUMLAH P4S'),
                  col('PRATAMA'),
                  col('MADYA'),
                  col('UTAMA'),
                  col('ADITAMA')
                ],
                rows: [
                  for (var i = 0; i < rows.length; i++)
                    DataRow(cells: [
                      DataCell(Text('${i + 1}'.padLeft(2, '0'))),
                      DataCell(Text(rows[i]['kabupaten'],
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text('${rows[i]['jumlah']}')),
                      DataCell(Text('${rows[i]['pratama']}')),
                      DataCell(Text('${rows[i]['madya']}')),
                      DataCell(Text('${rows[i]['utama']}')),
                      DataCell(Text('${rows[i]['aditama']}')),
                    ]),
                  if (total != null)
                    DataRow(
                        color: WidgetStateProperty.all(const Color(0xFFF1F5F2)),
                        cells: [
                          const DataCell(Text('')),
                          const DataCell(Text('TOTAL',
                              style: TextStyle(fontWeight: FontWeight.w800))),
                          for (final k in [
                            'jumlah',
                            'pratama',
                            'madya',
                            'utama',
                            'aditama'
                          ])
                            DataCell(Text('${total[k]}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800))),
                        ]),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
            _all
                ? 'Menampilkan seluruh wilayah'
                : 'Menampilkan ringkasan 5 wilayah dengan P4S terbanyak',
            style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        TextButton(
          onPressed: () {
            _all = !_all;
            _load();
          },
          child: Text(_all ? 'Tampilkan 5 teratas' : 'Tampilkan semua wilayah'),
        ),
        const AppFooter(),
      ]),
    );
  }
}
