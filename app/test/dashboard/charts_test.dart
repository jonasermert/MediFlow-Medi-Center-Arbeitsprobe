import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/data/workspace.dart';
import 'package:mediflow/domain/booking_schedule.dart';
import 'package:mediflow/features/dashboard/charts.dart';

void main() {
  testWidgets('seven day agenda and task progress', (tester) async {
    const key = ValueKey('summary');
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorSchemeSeed: const Color(0xff006b65)),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: Colors.white,
                child: SizedBox(
                  width: 360,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppointmentChart(
                          today: PracticeTime.at(2026, 12, 14),
                          items: [
                            for (final i in [0, 1, 2, 4, 5, 6, 7, 8])
                              (
                                id: i,
                                title: 'Demo',
                                start: PracticeTime.at(
                                  2026,
                                  12,
                                  14 + i ~/ 2,
                                  9 + i % 2,
                                ),
                                patientId: null,
                                staffId: null,
                                durationMinutes: 30,
                                status: BookingStatus.local,
                                progress: AppointmentProgress.scheduled,
                                seriesId: null,
                                seriesIndex: null,
                                seriesCount: null,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const TaskChart(
                          items: [
                            (id: 1, title: 'A', done: true, staffId: 1),
                            (id: 2, title: 'B', done: false, staffId: null),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../goldens/charts.png'),
    );
  });
}
