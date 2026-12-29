import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api.dart';
import '../../services/auth_provider.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class LoginPage extends StatefulWidget {
  const LoginPage();
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _id = TextEditingController(), _pw = TextEditingController();
  bool _busy = false, _hide = true, _remember = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final id = p.getString('ingat_id');
      if (mounted && id != null && _id.text.isEmpty) _id.text = id;
    });
  }

  Future<void> _login() async {
    if (_id.text.trim().isEmpty || _pw.text.isEmpty) {
      setState(() => _error = 'Email dan kata sandi wajib diisi');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context
          .read<AuthProvider>()
          .login(_id.text.trim(), _pw.text, remember: _remember);
      // minta Android/browser menawarkan simpan kata sandi
      TextInput.finishAutofillContext(shouldSave: _remember);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ListView(children: [
            Container(
              color: AppColors.green,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    AppLogo(light: true),
                    SizedBox(height: 40),
                    Text(
                        'Portal Administrasi Pusat Pelatihan Pertanian dan Perdesaan Swadaya',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            height: 1.25)),
                    SizedBox(height: 8),
                    Text(
                        'Akses terbatas untuk verifikator dan administrator BP2SDM Kementerian.',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    SizedBox(height: 24),
                    Text('BBPVP / Kementan',
                        style: TextStyle(color: Colors.white54, fontSize: 11)),
                  ]),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: AutofillGroup(
                onDisposeAction: AutofillContextAction.cancel,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Masuk ke Akun Administrator',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.green)),
                      const Text('Gunakan akun petugas yang terdaftar.',
                          style:
                              TextStyle(fontSize: 12, color: AppColors.muted)),
                      const SizedBox(height: 18),
                      Labeled(
                          'Email',
                          TextField(
                              controller: _id,
                              autofillHints: const [AutofillHints.username],
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                  hintText: 'nama@kementan.go.id'))),
                      Labeled(
                          'Kata Sandi',
                          TextField(
                            controller: _pw,
                            autofillHints: const [AutofillHints.password],
                            obscureText: _hide,
                            onSubmitted: (_) => _login(),
                            decoration: InputDecoration(
                                hintText: '••••••••',
                                suffixIcon: IconButton(
                                    icon: Icon(_hide
                                        ? Icons.visibility_off
                                        : Icons.visibility),
                                    onPressed: () =>
                                        setState(() => _hide = !_hide))),
                          )),
                      Row(children: [
                        Checkbox(
                            value: _remember,
                            onChanged: (v) =>
                                setState(() => _remember = v ?? true)),
                        const Text('Ingat saya',
                            style: TextStyle(fontSize: 12)),
                        const Spacer(),
                        TextButton(
                            onPressed: () => showMsg(context,
                                'Hubungi administrator BP2SDM untuk mengatur ulang kata sandi.'),
                            child: const Text('Lupa kata sandi?',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700))),
                      ]),
                      if (_error != null)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFBE0E0),
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: AppColors.red, fontSize: 12)),
                        ),
                      SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                              onPressed: _busy ? null : _login,
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Text('Masuk'))),
                      Center(
                          child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Kembali ke Beranda',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)))),
                    ]),
              ),
            ),
          ]),
        ),
      );
}
