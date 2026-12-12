import 'dart:convert';
import 'dart:io';

typedef TicketVersion = ({String code, String stage, int version});

abstract interface class TicketApi {
  Future<List<TicketVersion>> fetch(String site);
  Future<TicketVersion> write(String site, TicketVersion ticket);
}

/// The development server is only reachable through the device loopback.
class ServerpodTickets implements TicketApi {
  const ServerpodTickets({this.port = 8082});

  final int port;
  static const _codes = {'A12', 'A13', 'B04'};
  static const _stages = {'waiting', 'called', 'done'};

  TicketVersion _parse(Object? row) {
    if (row case {
      'code': String code,
      'stage': String stage,
      'version': int v,
    } when _codes.contains(code) && _stages.contains(stage) && v >= 0) {
      return (code: code, stage: stage, version: v);
    }
    throw const FormatException('Invalid ticket');
  }

  @override
  Future<List<TicketVersion>> fetch(String site) async {
    final (_, json) = await _request(site);
    if (json['tickets'] case List rows) {
      final tickets = rows.map(_parse).toList(growable: false);
      if (tickets.length == _codes.length &&
          tickets.map((t) => t.code).toSet().length == _codes.length) {
        return tickets;
      }
    }
    throw const FormatException('Incomplete queue');
  }

  @override
  Future<TicketVersion> write(String site, TicketVersion ticket) async {
    final (status, json) = await _request(site, ticket);
    final result = _parse(json);
    if (result.code != ticket.code ||
        (status == HttpStatus.ok) != (result.stage == ticket.stage)) {
      throw const FormatException('Invalid acknowledgement');
    }
    return result;
  }

  Future<(int, Map<String, dynamic>)> _request(
    String site, [
    TicketVersion? ticket,
  ]) async {
    const timeout = Duration(seconds: 5);
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..findProxy = (_) => 'DIRECT';
    Future<(int, Map<String, dynamic>)> send() async {
      final uri = Uri.http(
        '127.0.0.1:$port',
        '/api/queue',
        ticket == null ? {'site': site} : null,
      );
      final request = await client.openUrl(
        ticket == null ? 'GET' : 'POST',
        uri,
      );
      request.followRedirects = false;
      if (ticket != null) {
        final bytes = utf8.encode(
          jsonEncode({
            'site': site,
            'code': ticket.code,
            'stage': ticket.stage,
            'version': ticket.version,
          }),
        );
        request.headers.contentType = ContentType.json;
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close();
      final status = response.statusCode;
      if (status != HttpStatus.ok &&
          !(ticket != null && status == HttpStatus.conflict)) {
        throw HttpException('Queue returned $status');
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        if (bytes.length + chunk.length > 4096) throw const FormatException();
        bytes.addAll(chunk);
      }
      final json = jsonDecode(utf8.decode(bytes));
      if (json is! Map<String, dynamic> || json['site'] != site) {
        throw const FormatException('Invalid site');
      }
      return (status, json);
    }

    try {
      return await send().timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }
}
