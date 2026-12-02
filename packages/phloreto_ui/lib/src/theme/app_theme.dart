import 'package:flutter/material.dart';

import '../components/buttons/app_button_styles.dart';
import '../components/feedback/app_badge_styles.dart';
import '../components/feedback/app_chip_styles.dart';
import '../components/feedback/app_inline_message_styles.dart';
import '../components/feedback/app_menu_button_styles.dart';
import '../components/inputs/app_number_field_styles.dart';
import '../components/inputs/app_text_field_styles.dart';
import '../components/media/app_avatar_styles.dart';
import '../components/media/app_face_box_styles.dart';
import '../components/media/app_gallery_styles.dart';
import '../components/media/app_media_row_styles.dart';
import '../components/media/app_merge_preview_styles.dart';
import '../components/media/app_person_card_styles.dart';
import '../components/media/app_person_picker_row_styles.dart';
import '../components/surfaces/app_stat_card_styles.dart';
import '../tokens/tokens.dart';
import 'app_page_transitions.dart';

abstract final class AppTheme {
  static final ThemeData dark = _build(Brightness.dark);

  static final ThemeData light = _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final colors = switch (brightness) {
      Brightness.dark => AppColors.dark,
      Brightness.light => AppColors.light,
    };
    const typography = AppTypography.standard;
    final scheme = _colorScheme(colors, brightness);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      dividerColor: colors.border,
      splashFactory: NoSplash.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      hoverColor: colors.hover,
      highlightColor: colors.primaryWash,
      focusColor: colors.focusRingWash,
      iconTheme: IconThemeData(color: colors.text, size: 20),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
          TargetPlatform.iOS: AppPageTransitionsBuilder(),
          TargetPlatform.linux: AppPageTransitionsBuilder(),
          TargetPlatform.macOS: AppPageTransitionsBuilder(),
          TargetPlatform.windows: AppPageTransitionsBuilder(),
        },
      ),
      extensions: [
        colors,
        typography,
        AppButtonStyles.from(colors: colors, typography: typography),
        AppChipStyles.from(colors: colors, typography: typography),
        AppInlineMessageStyles.from(colors: colors, typography: typography),
        AppBadgeStyles.from(colors: colors, typography: typography),
        AppStatCardStyles.from(colors: colors, typography: typography),
        AppNumberFieldStyles.from(colors: colors, typography: typography),
        AppTextFieldStyles.from(colors: colors, typography: typography),
        AppAvatarStyles.from(colors: colors, typography: typography),
        AppPersonCardStyles.from(colors: colors, typography: typography),
        AppPersonPickerRowStyles.from(colors: colors, typography: typography),
        AppFaceBoxStyles.from(colors: colors, typography: typography),
        AppGalleryStyles.from(colors: colors, typography: typography),
        AppMediaRowStyles.from(colors: colors, typography: typography),
        AppMergePreviewStyles.from(colors: colors, typography: typography),
        AppMenuButtonStyles.from(colors: colors, typography: typography),
      ],
    );

    return base.copyWith(
      textTheme: typography.toTextTheme().apply(bodyColor: colors.text, displayColor: colors.text),
      primaryTextTheme: typography.toTextTheme().apply(bodyColor: colors.onPrimary, displayColor: colors.onPrimary),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.mdAll,
          side: BorderSide(color: colors.border),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: AppSizes.titleBarHeight,
        titleTextStyle: typography.h3.copyWith(color: colors.text),
        iconTheme: IconThemeData(color: colors.textMuted, size: 20),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return colors.textDimDisabled;
            if (states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)) return colors.text;
            return colors.textMuted;
          }),
          overlayColor: WidgetStatePropertyAll(colors.hover),
          shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppRadii.smAll)),
          minimumSize: const WidgetStatePropertyAll(Size(36, 36)),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppInputMetrics.paddingX,
          vertical: AppInputMetrics.paddingY,
        ),
        hintStyle: typography.body.copyWith(color: colors.textDim),
        labelStyle: typography.label.copyWith(color: colors.textMuted),
        floatingLabelStyle: typography.label.copyWith(color: colors.primary),
        helperStyle: typography.bodySm.copyWith(color: colors.textDim),
        errorStyle: typography.bodySm.copyWith(color: colors.dangerText),
        prefixIconColor: colors.textMuted,
        suffixIconColor: colors.textMuted,
        border: OutlineInputBorder(
          borderRadius: AppRadii.smAll,
          borderSide: BorderSide(color: colors.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.smAll,
          borderSide: BorderSide(color: colors.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.smAll,
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.smAll,
          borderSide: BorderSide(color: colors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.smAll,
          borderSide: BorderSide(color: colors.danger, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.smAll,
          borderSide: BorderSide(color: colors.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1, space: 1),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: AppRadii.xsAll,
          border: Border.all(color: colors.border),
        ),
        textStyle: typography.bodySm.copyWith(color: colors.text),
        waitDuration: const Duration(milliseconds: 500),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: typography.body.copyWith(color: colors.text),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.smAll,
          side: BorderSide(color: colors.border),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(colors.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppRadii.smAll,
              side: BorderSide(color: colors.border),
            ),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.surfaceRaised,
        contentTextStyle: typography.body.copyWith(color: colors.text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.smAll),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.lgAll,
          side: BorderSide(color: colors.border),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.text,
        unselectedLabelColor: colors.textMuted,
        indicatorColor: colors.primary,
        dividerColor: colors.border,
        labelStyle: typography.label,
        unselectedLabelStyle: typography.label,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.border,
        circularTrackColor: colors.border,
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: colors.primary,
        inactiveTrackColor: colors.border,
        thumbColor: colors.text,
        overlayColor: colors.primaryWash,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        valueIndicatorColor: colors.surfaceRaised,
        valueIndicatorTextStyle: typography.bodySm.copyWith(color: colors.text),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(colors.borderStrong),
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(4),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.primaryWash,
        selectionHandleColor: colors.primary,
      ),
    );
  }

  static ColorScheme _colorScheme(AppColors colors, Brightness brightness) {
    return ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      primaryContainer: colors.primaryWash,
      onPrimaryContainer: colors.text,
      secondary: colors.success,
      onSecondary: colors.onSuccess,
      secondaryContainer: colors.successContainer,
      onSecondaryContainer: colors.successText,
      tertiary: colors.warning,
      onTertiary: colors.onWarning,
      tertiaryContainer: colors.warningContainer,
      onTertiaryContainer: colors.text,
      error: colors.danger,
      onError: colors.onDanger,
      errorContainer: colors.dangerContainer,
      onErrorContainer: colors.dangerText,
      surface: colors.surface,
      onSurface: colors.text,
      onSurfaceVariant: colors.textMuted,
      outline: colors.borderStrong,
      outlineVariant: colors.border,
      shadow: colors.shadow,
      scrim: colors.scrim,
      inverseSurface: colors.text,
      onInverseSurface: colors.background,
      inversePrimary: colors.primaryHover,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: colors.background,
      surfaceContainerLow: colors.surface,
      surfaceContainer: colors.surface,
      surfaceContainerHigh: colors.surfaceRaised,
      surfaceContainerHighest: colors.surfaceRaised,
      surfaceDim: colors.background,
      surfaceBright: colors.surfaceRaised,
    );
  }
}
