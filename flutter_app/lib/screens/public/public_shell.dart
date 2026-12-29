import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/double_back.dart';
import '../admin/login_page.dart';
import 'check_status_page.dart';
import 'home_page.dart';
import 'register_page.dart';

class PublicController extends ChangeNotifier {
  int tab = 0;
  String? prefillNo;
  void go(int t, {String? no}) {
    tab = t;
    prefillNo = no;
    notifyListeners();
  }

  bool back() {
    if (tab == 0) return false;
    tab = 0;
    notifyListeners();
    return true;
  }
}

class PublicShell extends StatefulWidget {
  const PublicShell();
  @override
  State<PublicShell> createState() => _PublicShellState();
}

class _PublicShellState extends State<PublicShell> {
  final ctrl = PublicController();
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: ctrl,
        builder: (context, _) => DoubleBack(
          onBack: ctrl.back,
          child: Scaffold(
            appBar: AppBar(
              titleSpacing: 16,
              title: Row(children: const [
                AppLogo(),
                SizedBox(width: 8),
                Flexible(
                    child: Text('Sistem Pendataan P4S',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: AppColors.muted)))
              ]),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12)),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const LoginPage())),
                    child: const Text('Masuk Petugas',
                        style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            body: IndexedStack(index: ctrl.tab, children: [
              HomePage(ctrl: ctrl),
              RegisterPage(ctrl: ctrl),
              CheckStatusPage(ctrl: ctrl),
            ]),
            bottomNavigationBar: NavigationBar(
              selectedIndex: ctrl.tab,
              backgroundColor: Colors.white,
              indicatorColor: const Color(0xFFDDF0E2),
              onDestinationSelected: (i) => ctrl.go(i),
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home, color: AppColors.green),
                    label: 'Beranda'),
                NavigationDestination(
                    icon: Icon(Icons.edit_note_outlined),
                    selectedIcon: Icon(Icons.edit_note, color: AppColors.green),
                    label: 'Pendaftaran P4S'),
                NavigationDestination(
                    icon: Icon(Icons.manage_search),
                    selectedIcon:
                        Icon(Icons.manage_search, color: AppColors.green),
                    label: 'Cek Status'),
              ],
            ),
          ),
        ),
      );
}
