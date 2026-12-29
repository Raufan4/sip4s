import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_provider.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/double_back.dart';
import 'bantuan_page.dart';
import 'dashboard_page.dart';
import 'laporan_page.dart';
import 'master_page.dart';
import 'p4s_list_page.dart';
import 'penilaian_page.dart';

class AdminController extends ChangeNotifier {
  int tab = 0;
  String? statusFilter;
  void go(int t, {String? status}) {
    tab = t;
    statusFilter = status;
    notifyListeners();
  }

  bool back() {
    if (tab == 0) return false;
    tab = 0;
    statusFilter = null;
    notifyListeners();
    return true;
  }
}

class AdminShell extends StatefulWidget {
  const AdminShell();
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  final ctrl = AdminController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  static const _titles = [
    'Beranda',
    'Data P4S',
    'Penilaian',
    'Laporan',
    'Bantuan',
    'Data Master'
  ];
  static const _icons = [
    Icons.dashboard_outlined,
    Icons.list_alt,
    Icons.fact_check_outlined,
    Icons.bar_chart,
    Icons.volunteer_activism_outlined,
    Icons.settings_outlined
  ];

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  Widget _item(IconData ic, String t, bool sel, VoidCallback onTap) =>
      Container(
        decoration: BoxDecoration(
            color: sel ? AppColors.greenLight : null,
            border: Border(
                left: BorderSide(
                    color: sel ? AppColors.gold : Colors.transparent,
                    width: 4))),
        child: ListTile(
            leading: Icon(ic, color: Colors.white70),
            title: Text(t, style: const TextStyle(color: Colors.white)),
            onTap: onTap),
      );

  void _profile() {
    final a = context.read<AuthProvider>();
    Navigator.pop(context);
    showDialog(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text('Petugas Admin'),
              content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.nama ?? '-',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(a.email ?? '-'),
                    const SizedBox(height: 8),
                    Pill(a.isAdmin ? 'ADMIN' : 'VERIFIKATOR', AppColors.goldBg,
                        const Color(0xFF8A6A00)),
                  ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Tutup'))
              ],
            ));
  }

  bool _onBack() {
    final scaffold = _scaffoldKey.currentState;
    if (scaffold != null && scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
      return true;
    }
    return ctrl.back();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final pages = <Widget>[
          DashboardPage(ctrl: ctrl, key: const ValueKey('d')),
          P4sListPage(ctrl: ctrl, key: ValueKey('p${ctrl.statusFilter}')),
          const PenilaianPage(key: ValueKey('n')),
          const LaporanPage(key: ValueKey('l')),
          const BantuanPage(key: ValueKey('b')),
          const MasterPage(key: ValueKey('m')),
        ];
        return DoubleBack(
          onBack: _onBack,
          child: Scaffold(
            key: _scaffoldKey,
            appBar: AppBar(
                title: Text(_titles[ctrl.tab],
                    style: const TextStyle(fontWeight: FontWeight.w700))),
            drawer: Drawer(
              backgroundColor: AppColors.greenDark,
              child: SafeArea(
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(children: [
                      const AppLogo(light: true),
                      const SizedBox(width: 8),
                      Pill('ADMIN', AppColors.gold, AppColors.greenDark),
                    ]),
                  ),
                  for (var i = 0; i < (auth.isAdmin ? 6 : 5); i++)
                    _item(_icons[i], _titles[i], ctrl.tab == i, () {
                      Navigator.pop(context);
                      ctrl.go(i);
                    }),
                  const Spacer(),
                  const Divider(color: Colors.white24, height: 1),
                  _item(Icons.person_outline, 'Petugas Admin', false, _profile),
                  _item(Icons.logout, 'Keluar', false, () => auth.logout()),
                ]),
              ),
            ),
            body: pages[ctrl.tab],
          ),
        );
      },
    );
  }
}
