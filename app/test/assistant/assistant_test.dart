import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/assistant/assistant_api.dart';
import 'package:mediflow/data/appointments/reservation_sync.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/features/assistant/controller.dart';
import 'package:mediflow/features/assistant/screen.dart';
import 'package:mediflow/features/waiting_room/sync.dart';
import 'package:mediflow/main.dart';

const _question = 'Wann wird die Post abgeholt?';
const _fact = 'Die Post wird um 13:30 Uhr abgeholt.';
const _detail = 'Lege Briefe in die blaue Ablage.';

Map<String, dynamic> _response({
  String quote = _fact,
  String scope = 'center',
  String status = 'approved',
  int version = 2,
}) => {
  'mode': 'model',
  'site': 'center',
  'sources': [
    {
      'id': 'M-02',
      'title': 'Empfang Mitte',
      'section': 'Postabholung',
      'status': status,
      'version': version,
      'revision': '2026-12-12',
      'site': scope,
      'sentences': [_fact, _detail],
      'quotes': [quote],
    },
  ],
};

Future<ProviderContainer> _desk(
  AskHandbook ask, {
  Role role = Role.manager,
}) async {
  final desk = ProviderContainer(
    overrides: [
      serverModeProvider.overrideWithValue(true),
      ticketApiProvider.overrideWithValue(null),
      reservationApiProvider.overrideWithValue(null),
      assistantApiProvider.overrideWithValue(ask),
      signInRequestProvider.overrideWithValue(
        (name, _) async => {
          'username': name,
          'role': role.name,
          'sites': ['center', if (role == Role.manager) 'north'],
          'token': List.filled(64, 'c').join(),
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 30))
              .millisecondsSinceEpoch,
        },
      ),
    ],
  );
  addTearDown(desk.dispose);
  await desk.read(sessionProvider.notifier).authenticate(role.name, 'demo');
  return desk;
}

void main() {
  test(
    'the client rejects wrong sites, invented sentences and missing sources',
    () {
      for (final invalid in [
        _response(scope: 'north'),
        _response(status: 'draft'),
        _response(status: 'outdated'),
        _response(version: 0),
        _response(quote: 'Unbelegt'),
        {..._response(), 'site': 'north'},
        {..._response(), 'sources': []},
        {..._response(), 'mode': 'none'},
      ]) {
        expect(
          () => AssistantReply.parse(invalid, Site.center),
          throwsFormatException,
        );
      }
    },
  );

  test('a guest cannot start a request, even outside the router', () async {
    var called = false;
    final desk = await _desk((_, _) async {
      called = true;
      return AssistantReply.parse(_response(), Site.center);
    }, role: Role.guest);
    await desk.read(assistantProvider.notifier).ask(_question);
    expect(called, isFalse);
    expect(desk.read(assistantProvider), isEmpty);
  });

  test(
    'site changes, clearing and duplicate taps cannot resurrect a reply',
    () async {
      final pending = <Completer<AssistantReply>>[];
      final desk = await _desk((_, _) {
        final result = Completer<AssistantReply>();
        pending.add(result);
        return result.future;
      });
      final subscription = desk.listen(assistantProvider, (_, _) {});
      addTearDown(subscription.close);
      final controller = desk.read(assistantProvider.notifier);
      await controller.ask('  ');
      await controller.ask('x' * 241);
      final first = controller.ask(_question);
      await controller.ask(_question);
      expect(pending, hasLength(1));
      controller.clear();
      pending.first.complete(AssistantReply.parse(_response(), Site.center));
      await first;
      expect(desk.read(assistantProvider), isEmpty);
      final second = controller.ask(_question);
      desk.read(sessionProvider.notifier).switchSite(Site.north);
      pending.last.complete(AssistantReply.parse(_response(), Site.center));
      await second;
      expect(desk.read(assistantProvider), isEmpty);
    },
  );

  testWidgets(
    'model outages label the original excerpt instead of a generated answer',
    (tester) async {
      tester.view.physicalSize = const Size(320, 660);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final desk = await _desk((site, question) async {
        final json = _response();
        json['mode'] = 'unavailable';
        final source = (json['sources'] as List).single;
        source['quotes'] = source['sentences'];
        return AssistantReply.parse(json, site);
      }, role: Role.reception);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: desk,
          child: const MaterialApp(home: AssistantScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(_question));
      await tester.tap(find.text(_question));
      await tester.pumpAndSettle();
      expect(find.text('KI nicht verfügbar · Originalauszug'), findsOneWidget);
      expect(find.text('Lokale KI · Belegte Antwort'), findsNothing);
      expect(find.text('$_fact $_detail'), findsOneWidget);
      expect(find.text('Quelle · M-02'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 31));
    },
  );

  testWidgets('a phone opens the cited passage and clears the conversation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(350, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final requests = <String>[];
    final desk = await _desk((site, question) async {
      requests.add(question);
      return AssistantReply.parse(_response(), site);
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(container: desk, child: const MediFlow()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Praxisassistent'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_question));
    await tester.pumpAndSettle();
    expect(requests, [_question]);
    expect(find.text(_fact), findsOneWidget);
    expect(find.text(_detail), findsNothing);
    await tester.tap(find.text('Quelle · M-02'));
    await tester.pumpAndSettle();
    expect(find.text(_detail), findsOneWidget);
    expect(find.text('Freigegeben · Version 2'), findsOneWidget);
    expect(find.textContaining('Stand 2026-12-12'), findsOneWidget);
    await tester.tap(find.byTooltip('Verlauf löschen'));
    await tester.pumpAndSettle();
    expect(find.text(_fact), findsNothing);
    expect(find.text(_question), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 31));
  });

  testWidgets(
    'a failed question can be retried and an empty search gives no invented answer',
    (tester) async {
      var count = 0;
      final desk = await _desk((site, question) async {
        if (++count == 1) throw const FormatException('hidden');
        return AssistantReply.parse({
          'mode': 'none',
          'site': site.name,
          'sources': [],
        }, site);
      }, role: Role.reception);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: desk,
          child: const MaterialApp(home: AssistantScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Wer prüft den Monatsbericht?'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Wie ist das Wetter?');
      await tester.pump();
      await tester.tap(find.byTooltip('Frage senden'));
      await tester.pumpAndSettle();
      expect(find.textContaining('hidden'), findsNothing);
      await tester.tap(find.text('Erneut versuchen'));
      await tester.pumpAndSettle();
      expect(find.text('Kein passender Beleg'), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNothing);
      expect(count, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(minutes: 31));
    },
  );
}
