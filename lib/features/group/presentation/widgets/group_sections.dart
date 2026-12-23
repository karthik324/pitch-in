import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/group_settings.dart';
import '../group_copy.dart';

/// The blue group card: initials, name, "16 players · you organize", edit.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.onEdit,
  });

  final String name;
  final String subtitle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final glass = c.onBrand.withValues(alpha: 0.18);
    return Semantics(
      container: true,
      label: 'Group',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          color: c.brand,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: glass,
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                child: Text(
                  initials(name),
                  style: AppTypography.number(18).copyWith(color: c.onBrand),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: text.titleMedium!.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: c.onBrand,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: text.bodySmall!.copyWith(
                      fontSize: 13,
                      color: c.onBrandMuted,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit group name',
              onPressed: onEdit,
              style: IconButton.styleFrom(
                backgroundColor: glass,
                foregroundColor: c.onBrand,
                fixedSize: const Size.square(AppSizes.minTouch),
              ),
              icon: const Icon(LucideIcons.pencil, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// "GAME DEFAULTS" with an optional note on the right.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title.toUpperCase(),
              style: AppTypography.sectionLabel.copyWith(color: c.inkMuted),
            ),
          ),
        ),
        if (trailing != null)
          Text(trailing!, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// White rounded list with a hairline between rows.
class SettingsList extends StatelessWidget {
  const SettingsList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.divider),
            child,
          ],
        ],
      ),
    );
  }
}

/// A tappable default: label on the left, value in brand blue on the right.
/// A row that opens a web page ("Privacy Policy ↗").
class LinkRow extends StatelessWidget {
  const LinkRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      link: true,
      label: label,
      hint: 'Opens in your browser',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Icon(LucideIcons.externalLink, size: 16, color: c.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Red "Delete account" row at the bottom of the Group tab.
class DangerRow extends StatelessWidget {
  const DangerRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(LucideIcons.trash2, size: 18, color: c.danger),
                const SizedBox(width: AppSpacing.inCard),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: c.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;

  /// Null shows "Not set".
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final body = Theme.of(context).textTheme.bodyMedium!;
    return Semantics(
      button: true,
      label: '$label, ${value ?? GroupCopy.notSet}',
      hint: 'Edit',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Text(label, style: body),
                const SizedBox(width: AppSpacing.inCard),
                Expanded(
                  child: Text(
                    value ?? GroupCopy.notSet,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: value == null
                        ? body.copyWith(color: c.inkMuted)
                        : body.copyWith(
                            fontWeight: FontWeight.w600,
                            color: c.brand,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A read-only line, with an optional value on the right.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium!;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: body)),
            if (value != null)
              Text(value!, style: body.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

/// The organizer's own profile with Sign out.
class YouCard extends StatelessWidget {
  const YouCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.onSignOut,
    this.onEdit,
  });

  final String name;
  final String subtitle;
  final VoidCallback onSignOut;

  /// Null hides the pencil (no profile to edit).
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: CircleAvatar(
              radius: AppSizes.avatar / 2,
              backgroundColor: c.tint,
              child: Text(
                initials(name).characters.take(1).toString(),
                style: text.labelMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                  color: c.brand,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: text.titleSmall),
                const SizedBox(height: 1),
                Text(subtitle, style: text.bodySmall),
              ],
            ),
          ),
          if (onEdit != null)
            IconButton(
              tooltip: 'Edit your name and phone',
              onPressed: onEdit,
              style: IconButton.styleFrom(
                foregroundColor: c.inkMuted,
                fixedSize: const Size.square(AppSizes.minTouch),
              ),
              icon: const Icon(LucideIcons.pencil, size: 18),
            ),
          OutlinedButton(
            onPressed: onSignOut,
            style: OutlinedButton.styleFrom(
              foregroundColor: c.danger,
              side: BorderSide(color: c.border),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              // Visually 36 high, but the touch target is padded to 48.
              tapTargetSize: MaterialTapTargetSize.padded,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: text.labelMedium,
            ),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
