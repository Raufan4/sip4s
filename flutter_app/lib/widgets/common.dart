import 'package:flutter/material.dart';
import '../theme.dart';

class AppLogo extends StatelessWidget {
  final bool light;
  const AppLogo({this.light = false});
  @override
  Widget build(BuildContext context) {
    final c = light ? Colors.white : AppColors.green;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(color: light ? Colors.white : AppColors.green, borderRadius: BorderRadius.circular(6)),
        child: Text('SI', style: TextStyle(color: light ? AppColors.green : Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
      ),
      const SizedBox(width: 8),
      Text('SIP4S', style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 18)),
    ]);
  }
}

class AppFooter extends StatelessWidget {
  const AppFooter();
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Text('© Kementerian Pertanian RI - SIP4S. Hak Cipta Dilindungi.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.muted)),
      );
}

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const SectionCard({required this.child, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
        child: child,
      );
}

/// Kotak pemberitahuan kuning emas
class NoticeBox extends StatelessWidget {
  final String title;
  final String text;
  const NoticeBox(this.title, this.text);
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: AppColors.goldBg, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.gold)),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$title ', style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: text),
        ]), style: const TextStyle(fontSize: 12, color: Color(0xFF5B4A12))),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Pill(this.text, this.bg, this.fg);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .3)),
      );
}

Widget statusPill(String? s) {
  switch (s) {
    case 'AKTIF':
      return const Pill('AKTIF', Color(0xFFDDF0E2), AppColors.green);
    case 'BARU DAFTAR':
      return const Pill('BARU DAFTAR', Color(0xFFFFEFC2), Color(0xFF8A6A00));
    case 'TIDAK AKTIF':
      return const Pill('TIDAK AKTIF', Color(0xFFE5E8E6), Color(0xFF59635D));
    case 'TERVERIFIKASI':
      return const Pill('TERVERIFIKASI', Color(0xFFDDF0E2), AppColors.green);
    case 'DITOLAK':
      return const Pill('DITOLAK', Color(0xFFFBE0E0), AppColors.red);
    default:
      return const SizedBox.shrink();
  }
}

Widget kelasPill(String? k) =>
    k == null ? const Pill('BELUM DINILAI', Color(0xFFE5E8E6), Color(0xFF59635D)) : Pill(k.toUpperCase(), AppColors.blueBg, AppColors.blue);

class ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorBox(this.message, {this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 40, color: AppColors.muted),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
            ],
          ]),
        ),
      );
}

void showMsg(BuildContext c, String m, {bool error = false}) {
  ScaffoldMessenger.of(c).hideCurrentSnackBar();
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), backgroundColor: error ? AppColors.red : AppColors.green));
}

/// Label di atas kolom + teks petunjuk di bawah
class Labeled extends StatelessWidget {
  final String label;
  final Widget child;
  final String? hint;
  const Labeled(this.label, this.child, {this.hint});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 6),
          child,
          if (hint != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(hint!, style: const TextStyle(fontSize: 11, color: AppColors.muted))),
        ]),
      );
}
