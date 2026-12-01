import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_page.dart';

/// Player join page (Flutter web, opened from WhatsApp). No login.
class JoinPage extends StatelessWidget {
  const JoinPage({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
    title: 'Join game',
    designFile: 'Join.dc.html',
    showAppBar: false,
  );
}
