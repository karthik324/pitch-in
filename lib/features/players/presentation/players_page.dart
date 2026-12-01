import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_page.dart';

class PlayersPage extends StatelessWidget {
  const PlayersPage({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
    title: 'Players',
    designFile: 'Players.dc.html',
    showAppBar: false,
  );
}
