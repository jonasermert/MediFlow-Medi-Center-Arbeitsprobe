import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 4),
  responseDataCallback: (data) async {
    final stats = data?['profiles'];
    if (stats is! Map || (stats['frame_count'] as num? ?? 0) < 1) {
      throw StateError('No frame samples were reported.');
    }
    final report = File('build/bench/scroll.json');
    await report.parent.create(recursive: true);
    await report.writeAsString(jsonEncode(stats));
    final summary = {
      for (final e in stats.entries)
        if (e.value is num) e.key: e.value,
    };
    stdout.writeln('MEDIFLOW_FRAMES ${jsonEncode(summary)}');
  },
);
