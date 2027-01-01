import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/sync/demo_http.dart';
import 'package:mediflow/data/practice.dart';
import 'package:mediflow/data/appointments/reservation_api.dart';
import 'package:mediflow/data/appointments/reservation_store.dart';
import 'package:mediflow/data/appointments/reservation_sync.dart';
import 'package:mediflow/data/auth/session.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/dashboard/guest_summary.dart';
import 'package:mediflow/features/waiting_room/sync.dart';
import 'package:mediflow/main.dart';

class _Reservations implements ReservationApi {
  final submitted = <ReservationRequest>[];

  @override
  Future<Map<String, Set<String>>> occupied(DateTime day) async => {
    'north': <String>{},
  };

  @override
  Future<ReservationReply> submit(ReservationRequest request) async {
    submitted.add(request);
    return ReservationReply.confirmed;
  }
}

Map<String, dynamic> _profile(String name, Role role, List<Site> sites) => {
  'username': name,
  'role': role.name,
  'sites': sites.map((s) => s.name).toList(),
  'token': List.filled(64, 'b').join(),
  'expiresAt': DateTime.now()
      .add(const Duration(minutes: 30))
      .millisecondsSinceEpoch,
};

ProviderContainer _server(SignInRequest login, {_Reservations? api}) {
  final desk = ProviderContainer(
    overrides: [
      serverModeProvider.overrideWithValue(true),
      signInRequestProvider.overrideWithValue(login),
      if (api != null) reservationApiProvider.overrideWithValue(api),
    ],
  );
  addTearDown(desk.dispose);
  return desk;
}

void main() {
  test(
    'a site switch preserves the manager grant without a new login',
    () async {
      final desk = _server(
        (name, _) async => _profile(name, Role.manager, Site.values),
      );
      final controller = desk.read(sessionProvider.notifier);
      expect(
        () => controller.login(Site.center, Role.manager),
        throwsStateError,
      );
      await controller.authenticate('leitung', 'demo');
      final grant = desk.read(sessionProvider).grant!;
      controller.switchSite(Site.north);
      final current = desk.read(sessionProvider);
      expect(current.grant, same(grant));
      expect(current.role, Role.manager);
      expect(current.site, Site.north);
      expect(current.canEdit, isTrue);
    },
  );

  test(
    'reject malformed grants before a reception account can open both sites',
    () async {
      final desk = _server(
        (name, _) async => _profile(name, Role.reception, Site.values),
      );
      await expectLater(
        desk.read(sessionProvider.notifier).authenticate('mitte', 'demo'),
        throwsFormatException,
      );
      expect(desk.read(sessionProvider).role, isNull);
      expect(desk.read(connectionProvider), isNull);
    },
  );

  test('the north desk leaves pending center requests untouched', () async {
    final api = _Reservations();
    final desk = _server(
      (name, _) async => _profile(name, Role.reception, [Site.north]),
      api: api,
    );
    final day = PracticeTime.at(2098, 4, 6, 9);
    final files = desk.read(databasesProvider);
    for (final db in files.values) {
      await db.createAppointment('Test', day, sync: true);
    }
    final controller = desk.read(sessionProvider.notifier);
    await controller.authenticate('nord', 'demo');
    expect(() => controller.switchSite(Site.center), throwsStateError);
    await desk.read(reservationSyncProvider.notifier).run();
    expect(api.submitted.single.site, 'north');
    expect(
      await files[Site.center]!.reservationRequests(Site.center),
      hasLength(1),
    );
    expect(await files[Site.north]!.reservationRequests(Site.north), isEmpty);
    final availability = await desk.read(dayAvailabilityProvider(day).future);
    expect(availability.occupied.keys, [Site.north]);
    expect(availability.source, AvailabilitySource.server);
  });

  testWidgets(
    'a timer locks the app and clears the old token before another login',
    (tester) async {
      final desk = _server(
        (name, _) async => name == 'gast'
            ? _profile(name, Role.guest, [Site.center])
            : _profile(name, Role.reception, [Site.north]),
      );
      final controller = desk.read(sessionProvider.notifier);
      await controller.authenticate('nord', 'demo');
      final connection = desk.read(connectionProvider)!;
      await tester.pump(const Duration(minutes: 31));
      expect(desk.read(sessionProvider).role, isNull);
      expect(desk.read(sessionProvider).notice, contains('erneut anmelden'));
      await controller.authenticate('gast', 'demo');
      await expectLater(
        connection.request(path: '/api/session'),
        throwsA(isA<AccessDenied>()),
      );
      expect(desk.read(sessionProvider).summaryOnly, isTrue);
      expect(desk.read(sessionProvider).canEdit, isFalse);
      await tester.pump(const Duration(minutes: 31));
    },
  );

  testWidgets('a new guest cannot reopen the expired reception workspace', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final desk = ProviderContainer(
      overrides: [
        serverModeProvider.overrideWithValue(true),
        signInRequestProvider.overrideWithValue(
          (name, _) async => name == 'gast'
              ? _profile(name, Role.guest, [Site.center])
              : _profile(name, Role.reception, [Site.north]),
        ),
        ticketApiProvider.overrideWithValue(null),
        reservationApiProvider.overrideWithValue(null),
        guestSummaryProvider.overrideWith(
          (ref) async => (waiting: 1, called: 1, completed: 1),
        ),
      ],
    );
    addTearDown(desk.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: desk, child: const MediFlow()),
    );
    await tester.pumpAndSettle();
    Future<void> login(String name) async {
      await tester.enterText(find.byType(TextField).first, name);
      await tester.enterText(find.byType(TextField).last, 'demo');
      await tester.tap(find.text('Anmelden'));
      await tester.pumpAndSettle();
    }

    await login('nord');
    expect(find.textContaining('Nürnberg Nord'), findsOneWidget);
    expect(find.byTooltip('Standort wechseln'), findsNothing);
    expect(find.text('Praxisübersicht'), findsOneWidget);
    await tester.pump(const Duration(minutes: 31));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sitzung beendet'), findsOneWidget);
    await login('gast');
    expect(find.text('Nürnberg Mitte  ·  Gast'), findsOneWidget);
    expect(find.text('1 wartend'), findsOneWidget);
    expect(find.text('Praxisübersicht'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Praxisübersicht'), findsNothing);
    await tester.pump(const Duration(minutes: 31));
    await tester.pumpAndSettle();
    expect(find.text('Anmelden'), findsOneWidget);
  });

  testWidgets(
    'server login hides the role picker and clears a rejected password',
    (tester) async {
      tester.view.physicalSize = const Size(340, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final desk = _server((name, _) async => throw const AccessDenied(401));
      await tester.pumpWidget(
        UncontrolledProviderScope(container: desk, child: const MediFlow()),
      );
      await tester.pumpAndSettle();
      expect(find.text('Demo starten'), findsNothing);
      expect(find.text('Empfang'), findsNothing);
      expect(find.byType(TextField), findsNWidgets(2));
      final password = find.byType(TextField).last;
      expect(tester.widget<TextField>(password).obscureText, isTrue);
      await tester.enterText(find.byType(TextField).first, 'mitte');
      await tester.enterText(password, 'demo');
      await tester.ensureVisible(find.text('Anmelden'));
      await tester.tap(find.text('Anmelden'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Anmeldung fehlgeschlagen'), findsOneWidget);
      expect(tester.widget<TextField>(password).controller!.text, isEmpty);
      expect(desk.read(sessionProvider).role, isNull);
    },
  );
}
