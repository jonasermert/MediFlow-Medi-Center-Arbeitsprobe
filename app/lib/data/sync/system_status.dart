import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'demo_http.dart';
import '../practice.dart';
import '../auth/session.dart';

enum Component {
  assets('App-Ressourcen'),
  local('Lokale Datenbank'),
  api('Serverpod API'),
  database('PostgreSQL');

  const Component(this.label);
  final String label;
}

typedef Checks = Map<Component, bool?>;
typedef Sample = ({DateTime time, Checks checks});

Future<Checks> serverChecks(Future<Map<String, dynamic>> Function() get) async {
  try {
    final data = await get();
    if (data['service'] == 'mediflow' && data['database'] is bool) {
      return {
        Component.api: true,
        Component.database: data['database'] as bool,
      };
    }
  } catch (_) {
    // Do not expose transport errors or infer a database outage.
  }
  return {Component.api: false, Component.database: null};
}

final probeProvider = Provider<Future<Checks> Function()>((ref) {
  final server = ref.watch(serverModeProvider);
  final session = ref.watch(sessionProvider);
  final db = (!server || session.canEdit) ? ref.watch(databaseProvider) : null;
  return () async {
    final result = <Component, bool?>{};
    try {
      final bytes = await rootBundle.load('assets/mediflow.png');
      result[Component.assets] = bytes.lengthInBytes > 0;
    } catch (_) {
      result[Component.assets] = false;
    }
    if (db != null) {
      try {
        await db
            .customSelect('SELECT 1')
            .getSingle()
            .timeout(const Duration(seconds: 3));
        result[Component.local] = true;
      } catch (_) {
        result[Component.local] = false;
      }
    }
    if (server) {
      result.addAll(
        await serverChecks(() async {
          final (_, data) = await demoRequest(port: 8082, path: '/api/health');
          return data;
        }),
      );
    }
    return result;
  };
});

final historyProvider = NotifierProvider<StatusHistory, List<Sample>>(
  StatusHistory.new,
);

class StatusHistory extends Notifier<List<Sample>> {
  static const limit = 90;
  @override
  List<Sample> build() {
    ref.watch(probeProvider);
    return [];
  }

  Future<void> check() async {
    final probe = ref.read(probeProvider);
    final checks = await probe();
    if (!ref.mounted || probe != ref.read(probeProvider)) return;
    state = [(time: DateTime.now(), checks: checks), ...state.take(limit - 1)];
  }
}

Iterable<String> events(List<Sample> history) sync* {
  final failed = <Component>{};
  for (final sample in history.reversed) {
    for (final entry in sample.checks.entries) {
      final component = entry.key;
      final time = sample.time.toString().split('.').first;
      if (entry.value == false && failed.add(component)) {
        yield '$time · ${component.label} – Prüfung fehlgeschlagen';
      } else if (entry.value == true && failed.remove(component)) {
        yield '$time · ${component.label} – wieder verfügbar';
      }
    }
  }
}
