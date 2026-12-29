import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../widgets/common.dart';
import 'api.dart';

/// Proses 5.0: unduh laporan Excel (server memeriksa peran admin) lalu bagikan/buka dari HP.
Future<void> exportExcel(BuildContext context) async {
  try {
    showMsg(context, 'Menyiapkan file Excel...');
    final bytes = await Api.instance.download('/admin/laporan/excel');
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/laporan-sip4s.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
        subject: 'Laporan SIP4S');
  } on ApiException catch (e) {
    if (context.mounted) showMsg(context, e.message, error: true);
  } catch (e) {
    if (context.mounted) showMsg(context, 'Gagal menyimpan file: $e', error: true);
  }
}
