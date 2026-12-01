import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_page.dart';

class CreateGamePage extends StatelessWidget {
  const CreateGamePage({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderPage(title: 'New game', designFile: 'Create.dc.html');
}
