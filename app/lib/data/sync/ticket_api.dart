import 'dart:io';

import 'demo_http.dart';

typedef TicketVersion = ({String code, String stage, int version});

abstract interface class TicketApi {
  Future<List<TicketVersion>> fetch(String site);
  Future<TicketVersion> write(String site, TicketVersion ticket);
}

/// The development server is only reachable through the device loopback.
class ServerpodTickets implements TicketApi {
  const ServerpodTickets(this.connection);

  final SessionConnection connection;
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
    final result = await connection.request(
      path: '/api/queue',
      query: ticket == null ? {'site': site} : null,
      payload: ticket == null
          ? null
          : {
              'site': site,
              'code': ticket.code,
              'stage': ticket.stage,
              'version': ticket.version,
            },
    );
    if (result.$2['site'] != site) throw const FormatException('Invalid site');
    return result;
  }
}
