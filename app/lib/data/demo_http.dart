import 'dart:convert';
import 'dart:io';

/// Bounded, direct calls to the loopback-only demo. Never follow redirects.
Future<(int, Map<String, dynamic>)> demoRequest({
  required int port,
  required String path,
  String? bearer,
  Duration timeout = const Duration(seconds: 5),
  Map<String, String>? query,
  Map<String, Object>? payload,
}) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5)
    ..findProxy = (_) => 'DIRECT';
  Future<(int, Map<String, dynamic>)> send() async {
    final uri = Uri.http('127.0.0.1:$port', path, query);
    final request = await client.openUrl(payload == null ? 'GET' : 'POST', uri);
    request.followRedirects = false;
    if (bearer != null) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
    }
    if (payload != null) {
      final bytes = utf8.encode(jsonEncode(payload));
      request.headers.contentType = ContentType.json;
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close();
    final status = response.statusCode;
    if (status == HttpStatus.unauthorized || status == HttpStatus.forbidden) {
      throw AccessDenied(status);
    }
    if (status != HttpStatus.ok &&
        !(payload != null && status == HttpStatus.conflict)) {
      throw HttpException('Demo server returned $status');
    }
    final bytes = <int>[];
    await for (final chunk in response) {
      if (bytes.length + chunk.length > 4096) throw const FormatException();
      bytes.addAll(chunk);
    }
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map<String, dynamic>) throw const FormatException();
    return (status, json);
  }

  try {
    return await send().timeout(timeout);
  } finally {
    client.close(force: true);
  }
}

class AccessDenied implements Exception {
  const AccessDenied(this.status);
  final int status;
}

/// One in-memory connection per login. Old callbacks cannot close a new session.
class SessionConnection {
  SessionConnection(String token, this._onDenied) : _token = token;
  String? _token;
  final void Function() _onDenied;

  Future<(int, Map<String, dynamic>)> request({
    required String path,
    Duration timeout = const Duration(seconds: 5),
    Map<String, String>? query,
    Map<String, Object>? payload,
  }) async {
    final token = _token;
    if (token == null) throw const AccessDenied(401);
    try {
      final result = await demoRequest(
        port: 8082,
        path: path,
        query: query,
        payload: payload,
        bearer: token,
        timeout: timeout,
      );
      if (_token == null) throw const AccessDenied(401);
      return result;
    } on AccessDenied {
      if (_token != null) _onDenied();
      rethrow;
    }
  }

  void clear() => _token = null;

  Future<bool> revoke() async {
    final token = _token;
    clear();
    if (token == null) return true;
    try {
      await demoRequest(
        port: 8082,
        path: '/api/logout',
        bearer: token,
        payload: {},
      );
      return true;
    } on AccessDenied {
      return true;
    } catch (_) {
      return false;
    }
  }
}
