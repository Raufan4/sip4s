import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tombol kembali: mundur dulu lewat [onBack]; kalau sudah mentok, tekan 2x untuk keluar.
class DoubleBack extends StatefulWidget {
  const DoubleBack({required this.onBack, required this.child});

  /// Kembalikan true kalau tombol kembali sudah ditangani.
  final bool Function() onBack;
  final Widget child;

  @override
  State<DoubleBack> createState() => _DoubleBackState();
}

class _DoubleBackState extends State<DoubleBack> {
  DateTime? _last;

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvoked: (didPop) {
          if (didPop) return;
          if (widget.onBack()) {
            _last = null;
            return;
          }
          final now = DateTime.now();
          if (_last != null &&
              now.difference(_last!) < const Duration(seconds: 2)) {
            SystemNavigator.pop();
            return;
          }
          _last = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Tekan sekali lagi untuk keluar'),
                duration: Duration(seconds: 2)),
          );
        },
        child: widget.child,
      );
}
