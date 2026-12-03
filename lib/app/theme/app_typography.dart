import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Type scale from `docs/DESIGN.md`.
///
/// Headings and numbers: Space Grotesk 600–700.
/// Body: Inter.
///
/// Mapping onto Material's [TextTheme]:
/// | Role                   | Style            | Spec                  |
/// |------------------------|------------------|-----------------------|
/// | Hero (sign in)         | displayMedium    | Space Grotesk 44/700  |
/// | Hero intro             | [lead]           | Inter 17              |
/// | Big numbers            | displaySmall     | Space Grotesk 28/700  |
/// | Screen title           | headlineMedium   | Space Grotesk 26/700  |
/// | Game title             | headlineSmall    | Space Grotesk 22/700  |
/// | Card heading / number  | titleLarge       | Space Grotesk 20/600  |
/// | List item title        | titleMedium      | Inter 15/600          |
/// | Small title            | titleSmall       | Inter 14/600          |
/// | Body                   | bodyLarge/Medium | Inter 15 / 14         |
/// | Caption                | bodySmall        | Inter 12              |
/// | Button                 | labelLarge       | Inter 15/600          |
/// | Field label            | labelMedium      | Inter 13/600          |
/// | Chip / nav label       | labelSmall       | Inter 12/600          |
///
/// Section labels (13, uppercase, 0.8 letter-spacing) don't fit a Material
/// slot; use [AppTypography.sectionLabel] with `.toUpperCase()` text.
abstract final class AppTypography {
  static TextStyle _heading(
    double size,
    FontWeight weight, {
    double? letterSpacing,
    double? height,
  }) => GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: weight,
    letterSpacing: letterSpacing ?? 0,
    height: height,
  );

  static TextStyle _body(double size, FontWeight weight, {double? height}) =>
      // letterSpacing must be explicit: Material 3 otherwise fills in its own
      // defaults (0.1–0.5), making text noticeably wider than the designs.
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
      );

  static TextTheme textTheme({required Color ink, required Color muted}) {
    final theme = TextTheme(
      displayLarge: _heading(56, FontWeight.w700, letterSpacing: -1.5),
      displayMedium: _heading(
        44,
        FontWeight.w700,
        letterSpacing: -1.5,
        height: 1,
      ),
      displaySmall: _heading(28, FontWeight.w700, letterSpacing: -0.5),
      headlineLarge: _heading(32, FontWeight.w700, letterSpacing: -0.5),
      headlineMedium: _heading(26, FontWeight.w700, letterSpacing: -0.5),
      headlineSmall: _heading(22, FontWeight.w700),
      titleLarge: _heading(20, FontWeight.w600),
      titleMedium: _body(15, FontWeight.w600),
      titleSmall: _body(14, FontWeight.w600),
      bodyLarge: _body(15, FontWeight.w400, height: 1.4),
      bodyMedium: _body(14, FontWeight.w400, height: 1.4),
      bodySmall: _body(12, FontWeight.w400, height: 1.35),
      labelLarge: _body(15, FontWeight.w600),
      labelMedium: _body(13, FontWeight.w600),
      labelSmall: _body(12, FontWeight.w600),
    );
    return theme
        .apply(bodyColor: ink, displayColor: ink)
        .copyWith(bodySmall: theme.bodySmall!.copyWith(color: muted));
  }

  /// Intro paragraph on blue hero screens (sign in): Inter 17, 1.45 line
  /// height. Colour it with `onBrandMuted`.
  static TextStyle get lead => GoogleFonts.inter(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  /// "PAST GAMES"-style section label. Colour it with `inkMuted`.
  static TextStyle get sectionLabel => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
  );

  /// Space Grotesk for numbers in any size (amounts, counts, scores).
  static TextStyle number(double size, {FontWeight weight = FontWeight.w700}) =>
      _heading(size, weight);
}
