import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  test('Given typography When copyWith overrides a role Then only that role changes', () {
    final typography = AppTypography.standard;
    final body = typography.body.copyWith(fontSize: 99);
    final copied = typography.copyWith(body: body);

    expect(copied.body.fontSize, 99);
    expect(copied.display, typography.display);
    expect(typography.copyWith().display, typography.display);
  });

  test('Given two typographies When lerped Then every role interpolates', () {
    final a = AppTypography.standard;
    final b = AppTypography.standard.copyWith(
      display: AppTypography.standard.display.copyWith(fontSize: 48),
      body: AppTypography.standard.body.copyWith(fontSize: 20),
    );

    final mid = a.lerp(b, 0.5);
    expect(mid.display.fontSize, 42);
    expect(mid.body.fontSize, closeTo(16.75, 1e-9));
    expect(a.lerp(null, 0.5), same(a));
  });
}
