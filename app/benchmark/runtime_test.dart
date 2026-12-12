import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/waiting_room/queue.dart';

const warmup = 5;
const rounds = 5;
const perRound = 20;
typedef Samples = Map<String, List<int>>;

Map<String, num> summarize(List<int> values) {
  final sorted = values.toList()..sort();
  final n = sorted.length;
  return {
    'n': n,
    'medianMs': (sorted[(n - 1) ~/ 2] + sorted[n ~/ 2]) / 2000,
    'p95Ms': sorted[(n * .95).ceil() - 1] / 1000,
  };
}

Future<void> measureRound(Directory temp, int round, Samples samples) async {
  final file = File('${temp.path}/bench-$round.sqlite');
  final db = Practice(NativeDatabase.createInBackground(file));
  final c = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  try {
    c.read(sessionProvider.notifier).login(Site.center, Role.reception);
    final service = c.read(workspaceProvider);
    final queue = c.read(queueProvider.notifier);
    await c.read(queueProvider.future);
    await db.transaction(() async {
      await db.customStatement('DELETE FROM patients');
      await db.customStatement('''
        WITH RECURSIVE seq(i) AS (
          SELECT 1 UNION ALL SELECT i+1 FROM seq WHERE i<1000
        )
        INSERT INTO patients(name) SELECT printf('Demo %04d',1001-i) FROM seq
      ''');
    });
    final today = PracticeTime.now();
    final slot = PracticeTime.at(today.year, today.month, today.day + 1, 10);
    for (var i = -warmup; i < perRound; i++) {
      Future<T> timed<T>(String name, Future<T> Function() action) async {
        final watch = Stopwatch()..start();
        final value = await action();
        watch.stop();
        if (i >= 0) (samples[name] ??= []).add(watch.elapsedMicroseconds);
        return value;
      }

      final rows = await timed('profiles1000', db.patients);
      expect(rows, hasLength(1000));
      expect(rows.first.name, 'Demo 0001');
      expect(rows.last.name, 'Demo 1000');

      await timed('call', () => queue.advance('A12'));
      expect(c.read(queueProvider).requireValue['A12'], Stage.called);
      await queue.undo();
      expect(c.read(queueProvider).requireValue['A12'], Stage.waiting);

      final saved = await timed('book', () => service.book('Demo', slot));
      expect(saved, isTrue);
      final duplicate = await timed(
        'rejectDuplicate',
        () => service.book('Demo', slot),
      );
      expect(duplicate, isFalse);
      final appointments = await c.read(appointmentsProvider.future);
      await service.cancel(appointments.single.id);
    }
  } finally {
    c.dispose();
    await db.close();
  }
}

void main() {
  test('median and nearest-rank P95 preserve original sample order', () {
    final values = [for (var i = 100; i >= 1; i--) i * 1000];
    expect(summarize(values), {'n': 100, 'medianMs': 50.5, 'p95Ms': 95.0});
    expect(values.first, 100000);
  });

  // Plain test runs in real time. Widget tests use a simulated clock.
  test('time validated operations against disposable SQLite files', () async {
    final temp = await Directory.systemTemp.createTemp('mediflow-bench-');
    final samples = <String, List<int>>{};
    try {
      for (var round = 0; round < rounds; round++) {
        await measureRound(temp, round, samples);
      }
    } finally {
      await temp.delete(recursive: true);
    }
    expect(samples, hasLength(4));
    for (final values in samples.values) {
      expect(values, hasLength(rounds * perRound));
    }
    final stats = samples.map((k, v) => MapEntry(k, summarize(v)));
    final file = File('build/bench/runtime.json');
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'platform': Platform.operatingSystem,
        'dart': Platform.version,
        'mode': 'flutter test',
        'rounds': rounds,
        'warmupPerRound': warmup,
        'samplesPerRound': perRound,
        'summary': stats,
        'samplesUs': samples,
      }),
    );
    stdout.writeln('MEDIFLOW_RUNTIME ${jsonEncode(stats)}');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
