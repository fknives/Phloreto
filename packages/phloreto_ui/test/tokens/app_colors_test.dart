import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  test('Given colors When copyWith overrides a token Then only that token changes', () {
    final colors = AppTheme.dark.extension<AppColors>()!;
    final copied = colors.copyWith(primary: Colors.red);

    expect(copied.primary, Colors.red);
    expect(copied.background, colors.background);
    expect(colors.copyWith().background, colors.background);
  });

  test('Given two palettes When lerped Then every color interpolates', () {
    final dark = AppTheme.dark.extension<AppColors>()!;
    final light = AppTheme.light.extension<AppColors>()!;

    final mid = dark.lerp(light, 0.5);
    expect(mid.background, Color.lerp(dark.background, light.background, 0.5));
    expect(mid.primary, Color.lerp(dark.primary, light.primary, 0.5));
    expect(mid.danger, Color.lerp(dark.danger, light.danger, 0.5));
    expect(mid.shadow, Color.lerp(dark.shadow, light.shadow, 0.5));
    expect(dark.lerp(null, 0.5), same(dark));
  });
}
