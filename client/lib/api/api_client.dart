import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.fieldErrors = const {}});
  final int statusCode;
  final String message;

  /// Server validation errors keyed by form field, e.g. {'pan': ..., 'comm_address.pincode': ...}.
  /// Taken from FastAPI-style details whose loc is ["body", <part>, ...field path]. A form-level
  /// error has the key ''.
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class TokenStorage {
  static const _access = 'access_token';
  static const _refresh = 'refresh_token';
  final _storage = const FlutterSecureStorage();

  Future<String?> get accessToken => _storage.read(key: _access);
  Future<String?> get refreshToken => _storage.read(key: _refresh);

  Future<void> save(String access, String refresh) async {
    await _storage.write(key: _access, value: access);
    await _storage.write(key: _refresh, value: refresh);
  }

  Future<void> clear() async {
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
  }
}

class ApiClient {
  ApiClient(this.tokens);

  final TokenStorage tokens;
  final http.Client _http = http.Client();

  /// Called when the refresh token is rejected and the user must sign in again.
  void Function()? onSessionExpired;
  Future<bool>? _refreshing;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, [Object? body]) =>
      _send('POST', path, body: body);

  Future<dynamic> patch(String path, [Object? body]) =>
      _send('PATCH', path, body: body);

  Future<dynamic> put(String path, [Object? body]) =>
      _send('PUT', path, body: body);

  /// multipart/form-data upload. Non-string field values are sent as JSON.
  Future<dynamic> postMultipart(
    String path, {
    required Map<String, Object> fields,
    required Map<String, ({Uint8List bytes, String filename})> files,
  }) => _send('POST', path, multipart: (fields: fields, files: files));

  /// Raw response body, e.g. an image.
  Future<Uint8List> getBytes(String path) async =>
      await _send('GET', path, raw: true) as Uint8List;

  /// For endpoints that need no access token (login, OTP, refresh).
  Future<dynamic> postPublic(String path, [Object? body]) =>
      _send('POST', path, body: body, auth: false);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    ({
      Map<String, Object> fields,
      Map<String, ({Uint8List bytes, String filename})> files,
    })?
    multipart,
    bool auth = true,
    bool raw = false,
    bool retried = false,
  }) async {
    final uri = Uri.parse('${AppConfig.apiBaseUrl}$path')
        .replace(queryParameters: query);
    final http.BaseRequest request;
    if (multipart != null) {
      request = http.MultipartRequest(method, uri)
        ..fields.addAll({
          for (final e in multipart.fields.entries)
            e.key: e.value is String ? e.value as String : jsonEncode(e.value),
        })
        ..files.addAll([
          for (final e in multipart.files.entries)
            http.MultipartFile.fromBytes(
              e.key,
              e.value.bytes,
              filename: e.value.filename,
            ),
        ]);
    } else {
      request = http.Request(method, uri)
        ..headers['Content-Type'] = 'application/json';
      if (body != null) (request as http.Request).body = jsonEncode(body);
    }
    request.headers['Accept'] = 'application/json';
    if (auth) {
      final token = await tokens.accessToken;
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
    }

    http.Response res;
    try {
      res = await http.Response.fromStream(
        await _http.send(request).timeout(const Duration(seconds: 20)),
      );
    } on TimeoutException {
      throw ApiException(
        0,
        'The server took too long to respond. Please try again.',
      );
    } on Exception {
      throw ApiException(
        0,
        'Could not reach the server. Check your internet connection.',
      );
    }

    if (res.statusCode == 401 && auth && !retried && await _refresh()) {
      return _send(
        method,
        path,
        body: body,
        query: query,
        multipart: multipart,
        raw: raw,
        retried: true,
      );
    }

    if (raw && res.statusCode < 400) return res.bodyBytes;
    final decoded = res.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 400) {
      throw ApiException(
        res.statusCode,
        _errorMessage(decoded),
        fieldErrors: _fieldErrors(decoded),
      );
    }
    return decoded;
  }

  Future<bool> _refresh() {
    // Several requests can fail with 401 at once; share one refresh between them.
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<bool> _doRefresh() async {
    final refresh = await tokens.refreshToken;
    if (refresh == null) return false;
    try {
      final data = await postPublic('/api/auth/refresh', {
        'refresh_token': refresh,
      });
      await tokens.save(data['access_token'], data['refresh_token']);
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await tokens.clear();
        onSessionExpired?.call();
      }
      return false;
    }
  }

  static Map<String, String> _fieldErrors(dynamic decoded) {
    final detail = decoded is Map ? decoded['detail'] : null;
    if (detail is! List) return const {};
    final errors = <String, String>{};
    for (final item in detail) {
      if (item is! Map || item['loc'] is! List || item['msg'] is! String) {
        continue;
      }
      final loc = (item['loc'] as List).map((p) => '$p').toList();
      // ["body", "data", "pan"] -> "pan"; ["body", "email"] -> "email";
      // ["body", "data"] -> "" (about the form as a whole, not one field).
      final path = loc.length > 1 && loc[1] == 'data'
          ? loc.sublist(2)
          : loc.skip(1).toList();
      errors.putIfAbsent(
        path.join('.'),
        () => (item['msg'] as String).replaceFirst('Value error, ', ''),
      );
    }
    return errors;
  }

  static String _errorMessage(dynamic decoded) {
    final detail = decoded is Map ? decoded['detail'] : null;
    if (detail is String) return detail;
    if (detail is List && detail.isNotEmpty) {
      final msg = detail.first is Map ? detail.first['msg'] : null;
      if (msg is String) return msg.replaceFirst('Value error, ', '');
    }
    return 'Something went wrong. Please try again.';
  }
}
