import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jonas_theme/jonas_theme.dart' as jonas_theme;
import 'package:material_ui/material_ui.dart';
import 'package:mediflow/main.dart';

void main() {
  testWidgets('MediFlow uses Jonas Theme for both system color modes', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MediFlow()));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(
      app.theme!.colorScheme.primary,
      jonas_theme.TwColorExtension.light.primary,
    );
    expect(
      app.darkTheme!.colorScheme.primary,
      jonas_theme.TwColorExtension.dark.primary,
    );
    expect(
      app.theme!.scaffoldBackgroundColor,
      jonas_theme.TwColorExtension.light.background,
    );
    expect(
      app.darkTheme!.scaffoldBackgroundColor,
      jonas_theme.TwColorExtension.dark.background,
    );
    expect(
      app.theme!.textTheme.bodyMedium!.fontFamily,
      jonas_theme.TwTypography.fontFamily,
    );
    expect(app.themeMode, ThemeMode.system);
    expect(app.theme!.cardTheme.elevation, 0);
  });
}
