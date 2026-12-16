import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/env.dart';
import '../sharing/link_launcher.dart';

/// Opens the Terms or Privacy Policy in the browser; a snackbar if it can't.
Future<void> openLegalPage(BuildContext context, Uri url) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final ok = await context.read<LinkLauncher>().openUrl(url);
  if (!ok) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text("Couldn't open the page.")));
  }
}

/// "By continuing you agree to the Terms and Privacy Policy." with real
/// links (44 px tall, so they're easy to tap). With no [prefix], just the
/// two links: "Terms · Privacy Policy".
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, this.prefix, this.style});

  final String? prefix;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodySmall!;
    final linkStyle = base.copyWith(
      color: Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: Theme.of(context).colorScheme.primary,
    );

    Widget link(String label, Uri url) => TextButton(
      onPressed: () => openLegalPage(context, url),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: linkStyle,
        foregroundColor: linkStyle.color,
      ),
      child: Text(label, style: linkStyle),
    );

    final p = prefix;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (p != null) Text('$p ', style: base),
        link('Terms', Env.termsUrl),
        Text(p != null ? ' and ' : ' · ', style: base),
        link('Privacy Policy', Env.privacyUrl),
        if (p != null) Text('.', style: base),
      ],
    );
  }
}
