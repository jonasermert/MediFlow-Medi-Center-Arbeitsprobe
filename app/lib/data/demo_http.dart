import 'dart:convert';
import 'dart:io';

/// Bounded, direct calls to the loopback-only demo. Never follow redirects.
Future<(int, Map<String, dynamic>)> demoRequest({
  required int port,
  required String path,
  Map<String, String>? query,
  Map<String, Object>? payload,
}) async {
  const timeout = Duration(seconds: 5);
  final client = HttpClient()
    ..connectionTimeout = timeout
    ..findProxy = (_) => 'DIRECT';
  Future<(int, Map<String, dynamic>)> send() async {
    final uri = Uri.http('127.0.0.1:$port', path, query);
    final request = await client.openUrl(payload == null ? 'GET' : 'POST', uri);
    request.followRedirects = false;
    if (payload != null) {
      final bytes = utf8.encode(jsonEncode(payload));
      request.headers.contentType = ContentType.json;
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close();
    final status = response.statusCode;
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
