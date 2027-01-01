import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jonas_theme/jonas_theme.dart' as jonas_theme;
import 'package:material_ui/material_ui.dart';

import 'app/shell.dart';
import 'data/appointments/booking_clock.dart';
import 'data/practice.dart';
import 'data/auth/session.dart';
import 'features/dashboard/guest_summary.dart';
import 'features/auth/login.dart';

ThemeData _appTheme(Brightness brightness) {
  final source = brightness == Brightness.light
      ? jonas_theme.AppTheme.light
      : jonas_theme.AppTheme.dark;
  final colors = source.extension<jonas_theme.TwColorExtension>()!;
  final text = source.extension<jonas_theme.TwTextExtension>()!;
  OutlineInputBorder inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: color),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.primaryHover,
      onSecondary: colors.onPrimary,
      error: colors.destructive,
      onError: Colors.white,
      surface: colors.surface,
      onSurface: colors.text,
    ),
    scaffoldBackgroundColor: colors.background,
    fontFamily: jonas_theme.TwTypography.fontFamily,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.background,
      foregroundColor: colors.text,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceElevated,
      hintStyle: text.bodySm.copyWith(color: colors.textSubtle),
      border: inputBorder(colors.border),
      enabledBorder: inputBorder(colors.border),
      focusedBorder: inputBorder(colors.primary),
    ),
    dividerTheme: DividerThemeData(color: colors.border),
    cardTheme: const CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),
  );
}

final _lightTheme = _appTheme(Brightness.light);
final _darkTheme = _appTheme(Brightness.dark);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Each site has its own file and executor; the guided demo uses separate
  // in-memory executors. Drift's debug check only compares database types.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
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
      MaterialApp(
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: ThemeMode.system,
        home: const Scaffold(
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

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    if (session.role == null || session.summaryOnly) {
      return MaterialApp(
        key: ValueKey(session.summaryOnly),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('de')],
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: ThemeMode.system,
        home: session.summaryOnly ? const GuestSummary() : const LoginScreen(),
      );
    }
    return MaterialApp.router(
      key: ObjectKey(session.grant),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('de')],
      title: 'MediFlow',
      debugShowCheckedModeBanner: false,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
