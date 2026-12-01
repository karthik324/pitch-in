import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_page.dart';

class TeamsPage extends StatelessWidget {
  const TeamsPage({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
    title: 'Balanced teams',
    designFile: 'Teams.dc.html',
  );
}
