import 'package:flutter/widgets.dart';

/// Spacing tokens from `docs/DESIGN.md` ("Shape and spacing").
abstract final class AppSpacing {
  /// Screen side padding (organizer app).
  static const double screen = 20;

  /// Screen side padding on sign-in / setup screens.
  static const double screenAuth = 24;

  /// Gaps between blocks: 12–16.
  static const double blockGap = 14;
  static const double blockGapSm = 12;
  static const double blockGapLg = 16;

  /// Gaps inside cards: 8–10.
  static const double inCard = 10;
  static const double inCardSm = 8;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screen,
  );
  static const EdgeInsets screenAuthPadding = EdgeInsets.symmetric(
    horizontal: screenAuth,
  );
}

/// Corner radii from `docs/DESIGN.md`.
abstract final class AppRadius {
  /// Inputs & small buttons.
  static const double input = 12;

  /// Buttons (14–16).
  static const double button = 14;
  static const double buttonLg = 16;

  /// Cards.
  static const double card = 16;

  /// Hero card (next game, sign in).
  static const double hero = 20;

  /// Chips / pills.
  static const double pill = 999;

  /// Bottom sheet top corners.
  static const double sheet = 28;
}

/// Heights from `docs/DESIGN.md`.
abstract final class AppSizes {
  static const double input = 48;
  static const double button = 52;
  static const double buttonLg = 54;
  static const double chip = 42;
  static const double navBar = 76;
  static const double listRow = 56;

  /// Minimum touch target (CLAUDE.md: ≥ 44 px).
  static const double minTouch = 44;

  static const double avatar = 36;
  static const double borderThin = 1;
  static const double borderThick = 1.5;
}
