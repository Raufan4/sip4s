import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'public_shell.dart';

class HomePage extends StatefulWidget {
  final PublicController ctrl;
  const HomePage({required this.ctrl});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _no = TextEditingController();
  @override
  void dispose() {
    _no.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: const Pill(
              'LAYANAN PUBLIK RESMI', Color(0xFFDDF0E2), AppColors.green),
        ),
        const SizedBox(height: 12),
        const Text('Pendaftaran P4S Baru',
            style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: AppColors.green,
                height: 1.15)),
        const SizedBox(height: 8),
        const Text(
            'Isi formulir pendaftaran Pusat Pelatihan Pertanian dan Perdesaan Swadaya secara mandiri. Seluruh data diverifikasi langsung oleh petugas dinas pertanian setempat.',
            style: TextStyle(color: AppColors.muted, height: 1.45)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: FilledButton(
                  onPressed: () => widget.ctrl.go(1),
                  child: const Text('Pendaftaran P4S Baru'))),
          const SizedBox(width: 10),
          Expanded(
              child: OutlinedButton(
                  onPressed: () => widget.ctrl.go(2),
                  child: const Text('Cek Status'))),
        ]),
        const SizedBox(height: 14),
        const NoticeBox('Pemberitahuan resmi:',
            'Pendaftaran SIP4S tidak dipungut biaya apapun (Gratis). Verifikasi faktual lapangan akan dikoordinasikan langsung oleh Balai Penyuluhan Pertanian (BPP) atau Dinas Pertanian Kabupaten/Kota setempat.'),
        const SizedBox(height: 20),
        SectionCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Cek Status Pendaftaran P4S',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 4),
            const Text(
                'Masukkan nomor registrasi pendaftaran untuk melihat status verifikasi dan klasifikasi lembaga.',
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 14),
            Labeled(
                'Nomor Registrasi',
                TextField(
                    controller: _no,
                    textCapitalization: TextCapitalization.characters,
                    decoration:
                        const InputDecoration(hintText: 'REG-2025-0104')),
                hint: 'Format: REG-YYYY-XXXX'),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: () {
                    final v = _no.text.trim();
                    widget.ctrl.go(2, no: v.isEmpty ? null : v);
                  },
                  child: const Text('Cek Status')),
            ),
          ]),
        ),
        const AppFooter(),
      ]);
}
