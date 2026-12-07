import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';

/// "Signed in with Google" card on first-time setup, with a sign-out link
/// in case the wrong account was picked.
class GoogleAccountCard extends StatelessWidget {
  const GoogleAccountCard({
    super.key,
    required this.name,
    required this.email,
    required this.onSignOut,
  });

  final String? name;
  final String? email;

  /// Null disables the link (e.g. while submitting).
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final source = (name?.trim().isNotEmpty ?? false) ? name! : (email ?? '?');
    final initial = source.trim().characters.first.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.brand,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initial,
                    style: text.titleMedium!.copyWith(
                      color: c.onBrand,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Signed in with Google', style: text.titleSmall),
                    const SizedBox(height: 1),
                    if (email != null)
                      Text(
                        email!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(LucideIcons.check, size: 20, color: c.brand),
            ],
          ),
        ),
        TextButton(
          onPressed: onSignOut,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: text.labelMedium,
          ),
          child: const Text('Not you? Sign out'),
        ),
      ],
    );
  }
}
