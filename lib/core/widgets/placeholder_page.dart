import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Temporary body for screens that haven't been built yet.
/// Names the design file to build from.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.designFile,
    this.showAppBar = true,
    this.children = const [],
  });

  final String title;
  final String designFile;
  final bool showAppBar;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: showAppBar ? AppBar(title: Text(title)) : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            if (!showAppBar) ...[
              Text(title, style: text.headlineMedium),
              const SizedBox(height: AppSpacing.blockGap),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Not built yet. Design: docs/design/screens/$designFile',
                  style: text.bodyMedium,
                ),
              ),
            ),
            for (final child in children) ...[
              const SizedBox(height: AppSpacing.blockGapSm),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
