import 'package:flutter/material.dart';

import '../../../core/widgets/placeholder_page.dart';

class GroupPage extends StatelessWidget {
  const GroupPage({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
    title: 'Group',
    designFile: 'Group.dc.html',
    showAppBar: false,
  );
}
