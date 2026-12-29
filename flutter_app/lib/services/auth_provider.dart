import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

class AuthProvider extends ChangeNotifier {
  String? nama, email, role;
  bool get loggedIn => Api.instance.token != null;
  bool get isAdmin => role == 'admin';

  Future<void> restore() async {
    final p = await SharedPreferences.getInstance();
    Api.instance.token = p.getString('token');
    nama = p.getString('nama');
    email = p.getString('email');
    role = p.getString('role');
    Api.instance.onUnauthorized = () => logout();
    if (loggedIn) {
      try {
        await Api.instance.get('/auth/me');
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> login(String identifier, String password,
      {bool remember = true}) async {
    final r = await Api.instance
        .post('/auth/login', {'identifier': identifier, 'password': password});
    Api.instance.token = r['token'];
    nama = r['user']['nama'];
    email = r['user']['email'];
    role = r['user']['role'];
    final p = await SharedPreferences.getInstance();
    if (remember) {
      await p.setString('token', Api.instance.token!);
      await p.setString('nama', nama!);
      await p.setString('email', email!);
      await p.setString('role', role!);
      await p.setString('ingat_id', identifier);
    } else {
      await p.clear();
    }
    notifyListeners();
  }

  Future<void> logout() async {
    Api.instance.token = null;
    nama = email = role = null;
    final p = await SharedPreferences.getInstance();
    // 'ingat_id' sengaja disisakan supaya form login terisi lagi
    for (final k in ['token', 'nama', 'email', 'role']) {
      await p.remove(k);
    }
    notifyListeners();
  }
}
