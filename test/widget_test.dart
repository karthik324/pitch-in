import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pitch_in/app/app.dart';
import 'package:pitch_in/app/router/app_router.dart';
import 'package:pitch_in/app/router/routes.dart';
import 'package:pitch_in/app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('AppTheme', () {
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
      expect(theme.textTheme.bodyMedium!.fontFamily, contains('Inter'));
    });
  });

  group('Router', () {
    testWidgets('bottom nav switches between the three tabs', (tester) async {
      await tester.pumpWidget(
        PitchInApp(router: createRouter(initialLocation: Routes.games)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pitch In'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.tap(find.text('Players'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Players.dc.html'), findsOneWidget);

      await tester.tap(find.text('Group'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Group.dc.html'), findsOneWidget);
    });

    testWidgets('join link opens without the organizer nav', (tester) async {
      await tester.pumpWidget(
        PitchInApp(router: createRouter(initialLocation: Routes.join('abc'))),
      );
      await tester.pumpAndSettle();
      expect(find.text('Join game'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('game details is full screen over the shell', (tester) async {
      await tester.pumpWidget(
        PitchInApp(router: createRouter(initialLocation: Routes.game('g1'))),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Game.dc.html'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });
}
