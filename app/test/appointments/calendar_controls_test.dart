import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/features/appointments/calendar_controls.dart';

final _day = DateTime.utc(2026, 3, 29);

Widget _phone(Widget child) => MaterialApp(
  builder: (context, body) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
    child: body!,
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void _narrow(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.reset);
}

bool _focused(WidgetTester tester, Finder target) =>
    Focus.of(tester.element(target)).hasFocus;

void main() {
  testWidgets(
    'Day controls speak the destination and restore focus after the picker',
    (tester) async {
      _narrow(tester);
      var day = _day;
      await tester.pumpWidget(
        _phone(
          StatefulBuilder(
            builder: (context, change) => CalendarDayNavigation(
              day: day,
              previous: DateTime.utc(day.year, day.month, day.day - 1),
              next: DateTime.utc(day.year, day.month, day.day + 1),
              onChange: (value) => change(() => day = value),
              onPick: (_) => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Schließen'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp('Samstag, 28. März 2026')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp('Datum auswählen, Sonntag, 29. März 2026'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('Montag, 30. März 2026')),
        findsOneWidget,
      );
      expect(find.byTooltip('Vorheriger Tag'), findsOneWidget);
      expect(find.byTooltip('Nächster Tag'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_focused(tester, find.byIcon(Icons.chevron_left)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_focused(tester, find.text('29.03.2026')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();
      expect(_focused(tester, find.text('29.03.2026')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_focused(tester, find.byIcon(Icons.chevron_right)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('30.03.2026'), findsOneWidget);
      expect(_focused(tester, find.byIcon(Icons.chevron_right)), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  for (final minutes in [30, 60]) {
    testWidgets(
      'Spoken ranges and keyboard order at 200 percent, $minutes minutes',
      (tester) async {
        _narrow(tester);
        DateTime? selection;
        final slots = [
          DateTime.utc(2026, 3, 29, 8),
          DateTime.utc(2026, 3, 29, 8, 30),
        ];
        await tester.pumpWidget(
          _phone(
            StatefulBuilder(
              builder: (_, change) => BookingTimes(
                day: _day,
                slots: slots,
                selected: selection,
                durationMinutes: minutes,
                site: 'Nürnberg Nord',
                stepMinutes: 30,
                checking: false,
                onSelect: (date) => change(() => selection = date),
              ),
            ),
          ),
        );
        final end = minutes == 30 ? '08:30' : '09:00';
        expect(
          find.bySemanticsLabel(
            RegExp(
              'Frei, Nürnberg Nord, Sonntag, 29. März 2026, 08:00 bis $end Uhr, $minutes Minuten',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(RegExp('2 freie Startzeiten')),
          findsOneWidget,
        );
        for (final slot in slots) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          expect(_focused(tester, find.text(bookingTime(slot))), isTrue);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(selection, slots.last);
        final semantics = tester.getSemantics(find.byType(ChoiceChip).last);
        expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
        expect(
          tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).last.selected,
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Pending checks never announce a free time, offline choices are provisional',
    (tester) async {
      _narrow(tester);
      for (final pending in [true, false]) {
        await tester.pumpWidget(
          _phone(
            BookingTimes(
              day: _day,
              slots: [DateTime.utc(2026, 3, 29, 8)],
              selected: null,
              durationMinutes: 30,
              stepMinutes: 30,
              checking: pending,
              provisional: !pending,
              onSelect: (_) {},
            ),
          ),
        );
        expect(
          find.bySemanticsLabel(
            RegExp(
              pending ? 'Wird geprüft, Sonntag' : 'Vorläufig frei, Sonntag',
            ),
          ),
          findsOneWidget,
        );
        expect(
          tester.widget<ChoiceChip>(find.byType(ChoiceChip)).onSelected == null,
          pending,
        );
      }
    },
  );
}
