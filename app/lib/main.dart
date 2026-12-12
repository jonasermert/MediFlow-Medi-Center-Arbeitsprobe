import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/shell.dart';
import 'data/booking_clock.dart';
import 'data/practice.dart';
import 'data/session.dart';
import 'features/guest_summary.dart';
import 'features/login.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final db = {
      for (final site in Site.values) site: await Practice.open(site),
    };
    runApp(
      ProviderScope(
        overrides: [databasesProvider.overrideWithValue(db)],
        child: const MediFlow(),
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Lokaler Speicher nicht verfügbar. Bitte App neu starten.',
            ),
          ),
        ),
      ),
    );
  }
}

class MediFlow extends ConsumerStatefulWidget {
  const MediFlow({super.key});

  @override
  ConsumerState<MediFlow> createState() => _MediFlowState();
}

class _MediFlowState extends ConsumerState<MediFlow> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.invalidate(bookingNowProvider);
        ref.read(sessionProvider.notifier).checkOnResume();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  ThemeData theme(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xff006b65),
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session.role == null || session.summaryOnly) {
      return MaterialApp(
        key: ValueKey(session.summaryOnly),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('de')],
        debugShowCheckedModeBanner: false,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        home: session.summaryOnly ? const GuestSummary() : const LoginScreen(),
      );
    }
    return MaterialApp.router(
      key: ObjectKey(session.grant),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('de')],
      title: 'MediFlow',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      routerConfig: router,
    );
  }
}
