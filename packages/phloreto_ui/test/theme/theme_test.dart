import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

double _contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('theme tokens', () {
    for (final entry in {'dark': AppTheme.dark, 'light': AppTheme.light}.entries) {
      test('Given the ${entry.key} theme When its extensions are read Then colors and typography are present', () {
        final theme = entry.value;
        expect(theme.extension<AppColors>(), isNotNull);
        expect(theme.extension<AppTypography>(), isNotNull);
        expect(theme.extension<AppButtonStyles>(), isNotNull);
        expect(theme.extension<AppChipStyles>(), isNotNull);
        expect(theme.extension<AppInlineMessageStyles>(), isNotNull);
        expect(theme.extension<AppBadgeStyles>(), isNotNull);
        expect(theme.extension<AppStatCardStyles>(), isNotNull);
        expect(theme.extension<AppNumberFieldStyles>(), isNotNull);
        expect(theme.extension<AppTextFieldStyles>(), isNotNull);
        expect(theme.extension<AppAvatarStyles>(), isNotNull);
        expect(theme.extension<AppPersonCardStyles>(), isNotNull);
        expect(theme.extension<AppPersonPickerRowStyles>(), isNotNull);
        expect(theme.extension<AppGalleryStyles>(), isNotNull);
        expect(theme.extension<AppMergePreviewStyles>(), isNotNull);
        expect(theme.scaffoldBackgroundColor, theme.extension<AppColors>()!.background);
      });

      test('Given the ${entry.key} theme When each button variant and size is resolved Then a spec is returned', () {
        final styles = entry.value.extension<AppButtonStyles>()!;
        for (final variant in AppButtonVariant.values) {
          for (final size in AppButtonSize.values) {
            final spec = styles.specFor(variant, size);
            expect(spec.style, isA<ButtonStyle>());
            expect(spec.kind, isA<AppButtonKind>());
            expect(spec.iconSize, greaterThan(0));
          }
        }
      });

      test('Given the ${entry.key} theme When buttons are focused Then they show the focus ring', () {
        final colors = entry.value.extension<AppColors>()!;
        final styles = entry.value.extension<AppButtonStyles>()!;
        for (final variant in AppButtonVariant.values) {
          final spec = styles.specFor(variant, AppButtonSize.md);
          final side = spec.style.side?.resolve({WidgetState.focused});
          expect(side?.color, colors.focusRing, reason: '$variant focus border');
          expect(side?.width, AppButtonMetrics.focusRingWidth, reason: '$variant focus width');
          expect(
            spec.style.overlayColor?.resolve({WidgetState.focused}),
            colors.focusRingWash,
            reason: '$variant focus wash',
          );
        }
      });

      test('Given the ${entry.key} theme When each chip tone is resolved Then a spec is returned', () {
        final styles = entry.value.extension<AppChipStyles>()!;
        for (final tone in AppChipTone.values) {
          expect(styles.specFor(tone), isA<AppChipSpec>());
        }
      });

      test('Given the ${entry.key} theme When each badge tone is resolved Then a spec is returned', () {
        final styles = entry.value.extension<AppBadgeStyles>()!;
        for (final tone in AppChipTone.values) {
          expect(styles.specFor(tone), isA<AppBadgeSpec>());
        }
      });

      test('Given the ${entry.key} theme When stat card styles are read Then they resolve the neutral style', () {
        final colors = entry.value.extension<AppColors>()!;
        final spec = entry.value.extension<AppStatCardStyles>()!.spec;
        expect(spec.background, colors.surface);
        expect(spec.border, colors.border);
        expect(spec.iconColor, colors.textDim);
      });

      test(
        'Given the ${entry.key} theme When number field styles are read Then they resolve the expected text styles',
        () {
          final colors = entry.value.extension<AppColors>()!;
          final spec = entry.value.extension<AppNumberFieldStyles>()!.spec;
          expect(spec.labelStyle.color, colors.textMuted);
          expect(spec.valueStyle.color, colors.text);
          expect(spec.descriptionStyle.color, colors.textDim);
          expect(spec.iconColor, colors.textDim);
        },
      );

      test('Given the ${entry.key} theme When avatar styles are read Then they resolve the neutral style', () {
        final colors = entry.value.extension<AppColors>()!;
        final spec = entry.value.extension<AppAvatarStyles>()!.spec;
        expect(spec.background, colors.surfaceRaised);
        expect(spec.border, colors.border);
        expect(spec.placeholderStyle.color, colors.textMuted);
      });

      test('Given the ${entry.key} theme When person card styles are read Then they resolve the expected styles', () {
        final colors = entry.value.extension<AppColors>()!;
        final spec = entry.value.extension<AppPersonCardStyles>()!.spec;
        expect(spec.nameStyle.color, colors.text);
        expect(spec.unnamedStyle.color, colors.textMuted);
        expect(spec.hoverColor, colors.mediaHoverWash);
        expect(spec.focusColor, colors.focusRingWash);
        expect(spec.pinBackground, colors.primary);
        expect(spec.pinForeground, colors.onPrimary);
        expect(spec.pinBorder, colors.background);
      });

      test('Given the ${entry.key} theme When text and fill pairs are compared Then contrast meets the thresholds', () {
        final c = entry.value.extension<AppColors>()!;
        expect(_contrast(c.text, c.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.textMuted, c.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.onDanger, c.danger), greaterThanOrEqualTo(4.5));
        expect(c.danger, const Color(0xFFC2410C), reason: 'danger must stay orange-red');
        expect(_contrast(c.danger, c.background), greaterThanOrEqualTo(3.0));
        expect(_contrast(c.dangerText, c.background), greaterThanOrEqualTo(4.5));
        expect(_contrast(c.warningText, c.background), greaterThanOrEqualTo(4.5));
        expect(c.success, const Color(0xFF3E8E41), reason: 'success must match the logo leaf');
        expect(_contrast(c.success, c.background), greaterThanOrEqualTo(3.0));
        expect(_contrast(c.successText, c.background), greaterThanOrEqualTo(4.5));
      });
    }
  });

  group('theme transitions', () {
    test('Given dark and light themes When stat card styles lerp Then they interpolate', () {
      final dark = AppTheme.dark.extension<AppStatCardStyles>()!;
      final light = AppTheme.light.extension<AppStatCardStyles>()!;

      final mid = dark.lerp(light, 0.5);
      expect(mid.spec.background, Color.lerp(dark.spec.background, light.spec.background, 0.5));
      expect(mid.spec.border, Color.lerp(dark.spec.border, light.spec.border, 0.5));
      expect(mid.spec.iconColor, Color.lerp(dark.spec.iconColor, light.spec.iconColor, 0.5));
      expect(mid.spec.valueStyle.color, Color.lerp(dark.spec.valueStyle.color, light.spec.valueStyle.color, 0.5));
      expect(mid.spec.background, isNot(dark.spec.background));
      expect(mid.spec.background, isNot(light.spec.background));

      expect(dark.lerp(light, 0).spec.background, dark.spec.background);
      expect(dark.lerp(light, 1).spec.background, light.spec.background);
    });

    test('Given dark and light themes When component styles lerp Then every color interpolates', () {
      final dark = AppTheme.dark;
      final light = AppTheme.light;
      final mid = ThemeData.lerp(dark, light, 0.5);

      void expectColorLerp<T extends ThemeExtension<T>>(Color Function(T) read) {
        final a = read(dark.extension<T>()!);
        final b = read(light.extension<T>()!);
        final m = read(mid.extension<T>()!);
        expect(m, Color.lerp(a, b, 0.5), reason: '$T');
        expect(m, isNot(a), reason: '$T mid should not snap to the dark value');
        expect(m, isNot(b), reason: '$T mid should not snap to the light value');
      }

      expectColorLerp<AppAvatarStyles>((styles) => styles.spec.background);
      expectColorLerp<AppPersonCardStyles>((styles) => styles.spec.pinBackground);
      expectColorLerp<AppPersonPickerRowStyles>((styles) => styles.spec.selectedIconColor);
      expectColorLerp<AppFaceBoxStyles>((styles) => styles.primary.border);
      expectColorLerp<AppMediaRowStyles>((styles) => styles.highlightedBorder);
      expectColorLerp<AppGalleryStyles>((styles) => styles.spec.tileBackground);
      expectColorLerp<AppMergePreviewStyles>((styles) => styles.spec.countBackground);
      expectColorLerp<AppNumberFieldStyles>((styles) => styles.spec.iconColor);
      expectColorLerp<AppTextFieldStyles>((styles) => styles.specFor(AppTextFieldSize.title).style.color!);
      expectColorLerp<AppChipStyles>((styles) => styles.specFor(AppChipTone.primary).background);
      expectColorLerp<AppBadgeStyles>((styles) => styles.specFor(AppChipTone.primary).background);
      expectColorLerp<AppInlineMessageStyles>((styles) => styles.specFor(AppInlineMessageTone.info).background);
      expectColorLerp<AppMenuButtonStyles>((styles) => styles.spec.iconColor);
      expectColorLerp<AppButtonStyles>(
        (styles) => styles.specFor(AppButtonVariant.primary, AppButtonSize.md).style.backgroundColor!.resolve({})!,
      );
    });

    test('Given dark and light themes When button styles lerp Then state colors are lazy and cached', () {
      final dark = AppTheme.dark.extension<AppButtonStyles>()!;
      final light = AppTheme.light.extension<AppButtonStyles>()!;
      final mid = dark.lerp(light, 0.5);

      AppButtonSpec spec(AppButtonStyles styles) => styles.specFor(AppButtonVariant.primary, AppButtonSize.md);
      Color resolve(WidgetStateProperty<Color?>? property, Set<WidgetState> states) => property!.resolve(states)!;

      final darkStyle = spec(dark).style;
      final lightStyle = spec(light).style;
      final midStyle = spec(mid).style;

      for (final states in [
        <WidgetState>{},
        {WidgetState.hovered},
        {WidgetState.pressed},
        {WidgetState.focused},
        {WidgetState.disabled},
      ]) {
        expect(
          resolve(midStyle.backgroundColor, states),
          Color.lerp(resolve(darkStyle.backgroundColor, states), resolve(lightStyle.backgroundColor, states), 0.5),
          reason: 'background $states',
        );
        expect(
          resolve(midStyle.foregroundColor, states),
          Color.lerp(resolve(darkStyle.foregroundColor, states), resolve(lightStyle.foregroundColor, states), 0.5),
          reason: 'foreground $states',
        );
        expect(
          resolve(midStyle.overlayColor, states),
          Color.lerp(resolve(darkStyle.overlayColor, states), resolve(lightStyle.overlayColor, states), 0.5),
          reason: 'overlay $states',
        );
      }

      // The lazy lerp is memoized per transition instance.
      expect(identical(spec(mid), spec(mid)), isTrue);
    });

    test('Given an intermediate theme When lazy styles lerp again Then they interpolate from it', () {
      final dark = AppTheme.dark;
      final light = AppTheme.light;
      final mid = ThemeData.lerp(dark, light, 0.5);
      final retargeted = ThemeData.lerp(mid, dark, 0.5);

      void expectRetarget<T extends ThemeExtension<T>>(Color Function(T) read) {
        final midValue = read(mid.extension<T>()!);
        final darkValue = read(dark.extension<T>()!);
        expect(read(retargeted.extension<T>()!), Color.lerp(midValue, darkValue, 0.5), reason: '$T');
      }

      expectRetarget<AppChipStyles>((styles) => styles.specFor(AppChipTone.primary).background);
      expectRetarget<AppBadgeStyles>((styles) => styles.specFor(AppChipTone.primary).background);
      expectRetarget<AppInlineMessageStyles>((styles) => styles.specFor(AppInlineMessageTone.info).background);
      expectRetarget<AppTextFieldStyles>((styles) => styles.specFor(AppTextFieldSize.title).style.color!);
      expectRetarget<AppButtonStyles>(
        (styles) => styles.specFor(AppButtonVariant.primary, AppButtonSize.md).style.backgroundColor!.resolve({})!,
      );
    });
  });
}
