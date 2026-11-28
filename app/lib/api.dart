import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class Api {
  Api(this.token);
  final String? token;

  Uri _u(String path, [Map<String, String>? q]) => Uri.parse('$apiBase$path').replace(queryParameters: q);

  Map<String, String> get _h => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  dynamic _handle(http.Response r) {
    final body = r.body.isEmpty ? null : jsonDecode(r.body);
    if (r.statusCode >= 200 && r.statusCode < 300) return body;
    var msg = 'Erreur ${r.statusCode}';
    if (body is Map) {
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        msg = (errors.values.first as List).first.toString();
      } else if (body['message'] != null) {
        msg = body['message'].toString();
      }
    }
    throw ApiException(msg);
  }

  Future<Map<String, dynamic>> get(String path, [Map<String, String>? q]) async =>
      Map<String, dynamic>.from(_handle(await http.get(_u(path, q), headers: _h)));

  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async =>
      Map<String, dynamic>.from(_handle(await http.post(_u(path), headers: _h, body: jsonEncode(body ?? {}))));

  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) async =>
      Map<String, dynamic>.from(_handle(await http.patch(_u(path), headers: _h, body: jsonEncode(body))));

  Future<void> delete(String path) async => _handle(await http.delete(_u(path), headers: _h));
}
