import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_in/app/theme/app_theme.dart';
import 'package:pitch_in/core/config/env.dart';
import 'package:pitch_in/core/sharing/link_launcher.dart';
import 'package:pitch_in/core/widgets/legal_links.dart';

class _FailingLauncher implements LinkLauncher {
  @override
  Future<bool> openUrl(Uri url) async => false;

  @override
  Future<bool> openWhatsApp({required String phone, String? text}) async =>
      false;
}

void main() {
  test('legal pages live on the hosted site', () {
    // No JOIN_BASE_URL in tests: the Firebase address.
    expect(Env.privacyUrl.toString(), 'https://pitchin-play.web.app/privacy');
    expect(Env.termsUrl.toString(), 'https://pitchin-play.web.app/terms');
  });

  testWidgets('a link that won\'t open says so', (tester) async {
    await tester.pumpWidget(
      RepositoryProvider<LinkLauncher>.value(
        value: _FailingLauncher(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Center(
              child: LegalLinks(prefix: 'By continuing you agree to the'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('By continuing you agree to the '), findsOneWidget);
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't open the page."), findsOneWidget);
  });
}
