import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class Api {
  Api._();
  static final Api instance = Api._();
  String? token;
  void Function()? onUnauthorized;

  Uri _uri(String path, [Map<String, dynamic>? q]) {
    final query = <String, String>{};
    q?.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) query[k] = v.toString();
    });
    return Uri.parse('${AppConfig.baseUrl}/api$path').replace(queryParameters: query.isEmpty ? null : query);
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, dynamic>? query}) async {
    http.Response res;
    try {
      final req = http.Request(method, _uri(path, query))..headers.addAll(_headers);
      if (body != null) req.body = jsonEncode(body);
      res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 20)));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
    }
    final data = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    if (res.statusCode == 401 && token != null) onUnauthorized?.call();
    throw ApiException((data is Map ? data['message'] : null) ?? 'Terjadi kesalahan (${res.statusCode})', res.statusCode);
  }

  Future<dynamic> get(String p, {Map<String, dynamic>? query}) => _send('GET', p, query: query);
  Future<dynamic> post(String p, Object body) => _send('POST', p, body: body);
  Future<dynamic> put(String p, Object body) => _send('PUT', p, body: body);
  Future<dynamic> delete(String p) => _send('DELETE', p);

  Future<List<int>> download(String path) async {
    try {
      final res = await http.get(_uri(path), headers: _headers).timeout(const Duration(seconds: 60));
      if (res.statusCode == 200) return res.bodyBytes;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      throw ApiException(data['message'] ?? 'Gagal mengunduh', res.statusCode);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server.');
    }
  }
}
