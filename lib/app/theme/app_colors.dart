import 'package:flutter/material.dart';

/// Colour tokens from `docs/DESIGN.md`.
///
/// This is the only file that should contain hex values. Widgets read
/// colours through `Theme.of(context).colorScheme` or `context.colors`
/// (see [AppColorsX]).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brand,
    required this.brandDark,
    required this.brandHover,
    required this.ink,
    required this.inkMuted,
    required this.onBrand,
    required this.onBrandMuted,
    required this.background,
    required this.surface,
    required this.tint,
    required this.border,
    required this.inputBorder,
    required this.backupBorder,
    required this.divider,
    required this.warning,
    required this.warningBg,
    required this.warningBorder,
    required this.warningText,
    required this.danger,
  });

  /// Primary buttons, active tab, highlights, Team Blue.
  final Color brand;

  /// Team Blue panel on the lineup card.
  final Color brandDark;

  /// Pressed / link hover, text on light-blue tint.
  final Color brandHover;

  /// Main text.
  final Color ink;

  /// Secondary text, labels, inactive nav.
  final Color inkMuted;

  /// Text and icons on `brand` backgrounds.
  final Color onBrand;

  /// Secondary text on blue backgrounds.
  final Color onBrandMuted;

  /// Screen background (organizer app).
  final Color background;

  /// Cards, inputs, nav bar, join page background.
  final Color surface;

  /// Avatars, "Paid" chips, progress track, info banners.
  final Color tint;

  /// Card and divider borders.
  final Color border;

  /// Text fields, unselected chips.
  final Color inputBorder;

  /// Dashed border and badges of the backup list (Game details).
  final Color backupBorder;

  /// Row separators inside lists.
  final Color divider;

  /// Unpaid, late dropout, alert buttons.
  final Color warning;

  /// Alert / unpaid chip background.
  final Color warningBg;

  /// Alert border.
  final Color warningBorder;

  /// Text inside alerts.
  final Color warningText;

  /// Sign out.
  final Color danger;

  static const light = AppColors(
    brand: Color(0xFF1D4ED8),
    brandDark: Color(0xFF0B3B8C),
    brandHover: Color(0xFF1E3A8A),
    ink: Color(0xFF0B1F4D),
    inkMuted: Color(0xFF4A5B82),
    onBrand: Color(0xFFFFFFFF),
    onBrandMuted: Color(0xFFDCE7FF),
    background: Color(0xFFF3F7FF),
    surface: Color(0xFFFFFFFF),
    tint: Color(0xFFE6EEFF),
    border: Color(0xFFD6E2FB),
    inputBorder: Color(0xFFC9D8F8),
    backupBorder: Color(0xFFA9C1F5),
    divider: Color(0xFFEEF3FF),
    warning: Color(0xFFC2410C),
    warningBg: Color(0xFFFFF4EC),
    warningBorder: Color(0xFFF8D2B5),
    warningText: Color(0xFF7C2D12),
    danger: Color(0xFFB91C1C),
  );

  /// Soft shadow, used only on the floating summary card (join page):
  /// `0 6 20 rgba(11,31,77,0.08)`.
  List<BoxShadow> get floatingShadow => [
    BoxShadow(
      color: ink.withValues(alpha: 0.08),
      offset: const Offset(0, 6),
      blurRadius: 20,
    ),
  ];

  @override
  AppColors copyWith({
    Color? brand,
    Color? brandDark,
    Color? brandHover,
    Color? ink,
    Color? inkMuted,
    Color? onBrand,
    Color? onBrandMuted,
    Color? background,
    Color? surface,
    Color? tint,
    Color? border,
    Color? inputBorder,
    Color? backupBorder,
    Color? divider,
    Color? warning,
    Color? warningBg,
    Color? warningBorder,
    Color? warningText,
    Color? danger,
  }) {
    return AppColors(
      brand: brand ?? this.brand,
      brandDark: brandDark ?? this.brandDark,
      brandHover: brandHover ?? this.brandHover,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      onBrand: onBrand ?? this.onBrand,
      onBrandMuted: onBrandMuted ?? this.onBrandMuted,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      tint: tint ?? this.tint,
      border: border ?? this.border,
      inputBorder: inputBorder ?? this.inputBorder,
      backupBorder: backupBorder ?? this.backupBorder,
      divider: divider ?? this.divider,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      warningBorder: warningBorder ?? this.warningBorder,
      warningText: warningText ?? this.warningText,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      brand: l(brand, other.brand),
      brandDark: l(brandDark, other.brandDark),
      brandHover: l(brandHover, other.brandHover),
      ink: l(ink, other.ink),
      inkMuted: l(inkMuted, other.inkMuted),
      onBrand: l(onBrand, other.onBrand),
      onBrandMuted: l(onBrandMuted, other.onBrandMuted),
      background: l(background, other.background),
      surface: l(surface, other.surface),
      tint: l(tint, other.tint),
      border: l(border, other.border),
      inputBorder: l(inputBorder, other.inputBorder),
      backupBorder: l(backupBorder, other.backupBorder),
      divider: l(divider, other.divider),
      warning: l(warning, other.warning),
      warningBg: l(warningBg, other.warningBg),
      warningBorder: l(warningBorder, other.warningBorder),
      warningText: l(warningText, other.warningText),
      danger: l(danger, other.danger),
    );
  }
}

extension AppColorsX on BuildContext {
  /// All design tokens, including the ones `ColorScheme` has no slot for
  /// (e.g. `warningBorder`, `onBrandMuted`, `divider`).
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
