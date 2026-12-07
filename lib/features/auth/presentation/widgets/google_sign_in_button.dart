import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

/// "Continue with Google": the design's outlined button with Google's
/// official "G" logo (assets/images/google_g.png, from Google's sign-in
/// branding assets). google_sign_in 7 has no button widget on Android.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.loading = false,
  });

  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: double.infinity,
      height: AppSizes.buttonLg,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.ink,
          disabledBackgroundColor: c.surface,
          disabledForegroundColor: c.ink,
          side: BorderSide(color: c.inputBorder, width: AppSizes.borderThick),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.buttonLg),
          ),
          textStyle: Theme.of(
            context,
          ).textTheme.labelLarge!.copyWith(fontSize: 16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 20,
              child: loading
                  ? CircularProgressIndicator(strokeWidth: 2, color: c.brand)
                  : Image.asset(
                      'assets/images/google_g.png',
                      excludeFromSemantics: true,
                      filterQuality: FilterQuality.medium,
                    ),
            ),
            const SizedBox(width: 10),
            Text(loading ? 'Signing in…' : 'Continue with Google'),
          ],
        ),
      ),
    );
  }
}
