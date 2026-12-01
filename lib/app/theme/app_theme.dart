import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

export 'app_colors.dart';
export 'app_spacing.dart';
export 'app_typography.dart';

/// Builds the app's [ThemeData] from the `docs/DESIGN.md` tokens.
///
/// Light only: the designs are blue-on-white and define no dark palette.
abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light);

  static ThemeData _build(AppColors c) {
    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: c.brand,
      onPrimary: c.onBrand,
      primaryContainer: c.tint,
      onPrimaryContainer: c.brandHover,
      secondary: c.brandDark,
      onSecondary: c.onBrand,
      secondaryContainer: c.tint,
      onSecondaryContainer: c.brandHover,
      tertiary: c.warning,
      onTertiary: c.onBrand,
      tertiaryContainer: c.warningBg,
      onTertiaryContainer: c.warningText,
      error: c.danger,
      onError: c.onBrand,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkMuted,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface,
      surfaceContainerHighest: c.tint,
      outline: c.inputBorder,
      outlineVariant: c.border,
      shadow: c.ink,
      scrim: c.ink,
      surfaceTint: Colors.transparent,
    );

    final text = AppTypography.textTheme(ink: c.ink, muted: c.inkMuted);

    final inputRadius = BorderRadius.circular(AppRadius.input);
    OutlineInputBorder inputBorder(
      Color color, [
      double width = AppSizes.borderThick,
    ]) => OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide(color: color, width: width),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.buttonLg),
    );
    const buttonSize = Size(AppSizes.minTouch, AppSizes.button);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [c],
      textTheme: text,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.divider,
      splashFactory: InkSparkle.splashFactory,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,

      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.screen,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: c.ink, size: 22),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),

      iconTheme: IconThemeData(color: c.ink, size: 22),

      // Primary button: brand fill, white 15–16/600–700 text, radius 14–16.
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: c.brand,
              foregroundColor: c.onBrand,
              disabledBackgroundColor: c.tint,
              disabledForegroundColor: c.inkMuted,
              minimumSize: buttonSize,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: buttonShape,
              textStyle: text.labelLarge!.copyWith(fontSize: 16),
            ).copyWith(
              overlayColor: WidgetStatePropertyAll(
                c.brandHover.withValues(alpha: 0.24),
              ),
            ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.brand,
          foregroundColor: c.onBrand,
          elevation: 0,
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: text.labelLarge!.copyWith(fontSize: 16),
        ),
      ),

      // Secondary button: white, 1.5 px brand border, brand text.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.brand,
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: buttonShape,
          side: BorderSide(color: c.brand, width: AppSizes.borderThick),
          textStyle: text.labelLarge,
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.brand,
          minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.input),
          ),
          textStyle: text.labelLarge,
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.brand,
        foregroundColor: c.onBrand,
        elevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.buttonLg),
        ),
      ),

      // Text fields: 48 high, radius 12, 1.5 px inputBorder.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        isDense: true,
        constraints: const BoxConstraints(minHeight: AppSizes.input),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: text.bodyLarge!.copyWith(color: c.inkMuted),
        labelStyle: text.labelMedium!.copyWith(color: c.inkMuted),
        floatingLabelStyle: text.labelMedium!.copyWith(color: c.brand),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall!.copyWith(color: c.danger),
        prefixIconColor: c.inkMuted,
        suffixIconColor: c.inkMuted,
        border: inputBorder(c.inputBorder),
        enabledBorder: inputBorder(c.inputBorder),
        focusedBorder: inputBorder(c.brand, 2),
        errorBorder: inputBorder(c.danger),
        focusedErrorBorder: inputBorder(c.danger, 2),
        disabledBorder: inputBorder(c.border),
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.brand,
        selectionColor: c.brand.withValues(alpha: 0.2),
        selectionHandleColor: c.brand,
      ),

      // Card: white, 1 px border, radius 16, no elevation.
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: c.border),
        ),
      ),

      // Chip / position picker: selected = brand fill + white text;
      // unselected = white + inputBorder.
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.brand,
        disabledColor: c.tint,
        checkmarkColor: c.onBrand,
        showCheckmark: false,
        labelStyle: text.labelMedium!.copyWith(color: c.ink),
        secondaryLabelStyle: text.labelMedium!.copyWith(color: c.onBrand),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: const StadiumBorder(),
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: c.brand, width: AppSizes.borderThick)
              : BorderSide(color: c.inputBorder, width: AppSizes.borderThick),
        ),
        color: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.brand : c.surface,
        ),
      ),

      dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),

      listTileTheme: ListTileThemeData(
        minTileHeight: AppSizes.listRow,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        iconColor: c.inkMuted,
        textColor: c.ink,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
      ),

      // Bottom nav: 76 high, white, top border, active = brand 600,
      // inactive = inkMuted 500, no Material pill indicator.
      navigationBarTheme: NavigationBarThemeData(
        height: AppSizes.navBar,
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected) ? c.brand : c.inkMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? text.labelSmall!.copyWith(color: c.brand)
              : text.labelSmall!.copyWith(
                  color: c.inkMuted,
                  fontWeight: FontWeight.w500,
                ),
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: c.inputBorder,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.hero),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium!.copyWith(color: c.onBrand),
        actionTextColor: c.onBrandMuted,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.brand,
        linearTrackColor: c.tint,
        circularTrackColor: c.tint,
        linearMinHeight: 6,
        borderRadius: BorderRadius.circular(3),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(c.surface),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.brand : c.inputBorder,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.brand : c.surface,
        ),
        checkColor: WidgetStatePropertyAll(c.onBrand),
        side: BorderSide(color: c.inputBorder, width: AppSizes.borderThick),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.ink,
          selectedBackgroundColor: c.brand,
          selectedForegroundColor: c.onBrand,
          side: BorderSide(color: c.inputBorder, width: AppSizes.borderThick),
          textStyle: text.labelMedium,
          minimumSize: const Size(AppSizes.minTouch, AppSizes.chip),
        ),
      ),
    );
  }
}
