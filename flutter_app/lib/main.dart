import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/public/public_shell.dart';
import 'services/auth_provider.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ChangeNotifierProvider(
      create: (_) => AuthProvider(), child: const Sip4sApp()));
}

class Sip4sApp extends StatelessWidget {
  const Sip4sApp();
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SIP4S',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Root(),
      );
}

class _Root extends StatefulWidget {
  const _Root();
  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late final Future<void> _init;
  @override
  void initState() {
    super.initState();
    _init = context.read<AuthProvider>().restore();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return FutureBuilder(
      future: _init,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return auth.loggedIn ? const AdminShell() : const PublicShell();
      },
    );
  }
}
