import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pitch_in/app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final theme = AppTheme.light();
  const c = AppColors.light;

  test('maps DESIGN.md tokens onto the ColorScheme', () {
    expect(theme.colorScheme.primary, c.brand);
    expect(theme.colorScheme.onSurface, c.ink);
    expect(theme.colorScheme.onSurfaceVariant, c.inkMuted);
    expect(theme.colorScheme.surface, c.surface);
    expect(theme.scaffoldBackgroundColor, c.background);
    expect(theme.colorScheme.tertiary, c.warning);
    expect(theme.colorScheme.error, c.danger);
  });

  test('exposes all tokens as a ThemeExtension', () {
    expect(theme.extension<AppColors>(), c);
    expect(c.brand, const Color(0xFF1D4ED8));
    expect(c.warningBorder, const Color(0xFFF8D2B5));
  });

  test('uses Space Grotesk for headings and Inter for body', () {
    expect(
      theme.textTheme.headlineMedium!.fontFamily,
      contains('SpaceGrotesk'),
    );
    expect(theme.textTheme.headlineMedium!.fontSize, 26);
    expect(theme.textTheme.displayMedium!.fontSize, 44);
    expect(theme.textTheme.bodyMedium!.fontFamily, contains('Inter'));
  });

  test('text has no Material default letter-spacing', () {
    final t = theme.textTheme;
    for (final style in [
      t.bodyLarge,
      t.bodyMedium,
      t.bodySmall,
      t.labelLarge,
      t.titleMedium,
    ]) {
      expect(style!.letterSpacing, 0);
    }
    expect(t.headlineMedium!.letterSpacing, -0.5);
  });
}
