import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class SuccessPage extends StatelessWidget {
  final String noReg;
  const SuccessPage({required this.noReg});

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) Navigator.pop(context, 'baru');
        },
        child: Scaffold(
          appBar:
              AppBar(automaticallyImplyLeading: false, title: const AppLogo()),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            const SizedBox(height: 16),
            SectionCard(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                const CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.green,
                    child: Icon(Icons.check, color: Colors.white, size: 18)),
                const SizedBox(height: 8),
                const Text('LANGKAH 2 DARI 2',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.green)),
                const SizedBox(height: 10),
                const Text('Pendaftaran Berhasil Terkirim!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.green)),
                const SizedBox(height: 6),
                const Text(
                    'Berkas registrasi Anda telah tersimpan ke pangkalan data terpusat SIP4S Kementerian Pertanian.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 13)),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE3EFE5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.greenLight)),
                  child: Column(children: [
                    const Text('NOMOR REGISTRASI ANDA',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    SelectableText(noReg,
                        style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: AppColors.text)),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36)),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: noReg));
                        showMsg(context, 'Nomor registrasi disalin');
                      },
                      child: const Text('Salin Nomor'),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                const Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text:
                              'Simpan nomor registrasi untuk mengecek status berkas pada menu '),
                      TextSpan(
                          text: 'Cek Status',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: '.'),
                    ]),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12)),
                const SizedBox(height: 16),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: () => Navigator.pop(context, 'cek'),
                        child: const Text('Periksa progres verifikasi'))),
                const SizedBox(height: 8),
                SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, 'baru'),
                        child: const Text('Daftarkan P4S lainnya'))),
              ]),
            ),
            const AppFooter(),
          ]),
        ),
      );
}
