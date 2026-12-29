import 'package:flutter/material.dart';
import '../../services/api.dart';
import '../../services/format.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'admin_shell.dart';
import 'p4s_detail_page.dart';

class DashboardPage extends StatefulWidget {
  final AdminController ctrl;
  const DashboardPage({required this.ctrl, super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<dynamic> _f;
  @override
  void initState() {
    super.initState();
    _f = Api.instance.get('/admin/dashboard');
  }

  void _reload() => setState(() => _f = Api.instance.get('/admin/dashboard'));

  Widget _stat(String label, num v, {bool full = false}) => Expanded(
        flex: full ? 2 : 1,
        child: SectionCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.muted, fontWeight: FontWeight.w700, letterSpacing: .4)),
            const SizedBox(height: 4),
            Text(fmtRibu(v), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.green)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (s.hasError) return ErrorBox(s.error.toString(), onRetry: _reload);
          final d = s.data as Map<String, dynamic>;
          final List terbaru = d['terbaru'];
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              const Text('Beranda', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.green)),
              const Text('Ringkasan operasional dan permohonan registrasi P4S', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 14),
              Row(children: [_stat('TOTAL P4S', d['total'], full: true)]),
              const SizedBox(height: 10),
              Row(children: [_stat('PENDAFTAR BARU', d['pendaftar_baru']), const SizedBox(width: 10), _stat('P4S AKTIF', d['aktif'])]),
              const SizedBox(height: 18),
              Row(children: [
                const Expanded(child: Text('Pendaftar Terbaru', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                TextButton(onPressed: () => widget.ctrl.go(1, status: 'BARU DAFTAR'), child: const Text('Lihat Semua Permohonan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
              ]),
              const Text('Permohonan masuk yang memerlukan verifikasi kelengkapan dokumen administratif', style: TextStyle(fontSize: 11, color: AppColors.muted)),
              const SizedBox(height: 8),
              if (terbaru.isEmpty) const SectionCard(child: Text('Belum ada pendaftar baru.')),
              for (final p in terbaru)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => P4sDetailPage(id: p['id_p4s'])));
                      _reload();
                    },
                    child: SectionCard(
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p['nama_p4s'], style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text('${p['nama_ketua']}  |  ${p['kabupaten']}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            const SizedBox(height: 4),
                            Text('Masuk: ${fmtTanggal(p['tgl_daftar'])}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          statusPill(p['status']),
                          const SizedBox(height: 6),
                          const Text('Lihat', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w700, fontSize: 12)),
                        ]),
                      ]),
                    ),
                  ),
                ),
              Text('Menampilkan ${terbaru.length} permohonan terbaru dari ${fmtRibu(d['pendaftar_baru'])} pendaftar baru', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
              const AppFooter(),
            ]),
          );
        },
      );
}
