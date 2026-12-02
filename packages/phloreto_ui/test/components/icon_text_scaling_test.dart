import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('Given paired icons at scale 1.0 When they are built Then they keep their base size', (tester) async {
    await _pump(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppChip(label: 'up to date', icon: Symbols.check_rounded, tone: AppChipTone.success),
          AppButton(label: 'Sync', icon: Symbols.sync_rounded, onPressed: () {}),
          AppButton(label: 'Open', size: AppButtonSize.sm, icon: Symbols.folder_open_rounded, onPressed: () {}),
        ],
      ),
    );

    expect(tester.getSize(find.byIcon(Symbols.check_rounded)).width, AppChipMetrics.iconSize);
    expect(tester.getSize(find.byIcon(Symbols.sync_rounded)).width, AppButtonMetrics.iconSizeMd);
    expect(tester.getSize(find.byIcon(Symbols.folder_open_rounded)).width, AppButtonMetrics.iconSizeSm);
  });

  testWidgets('Given a chip icon When the text scale changes Then the icon follows', (tester) async {
    await _pump(
      tester,
      const AppChip(label: 'up to date', icon: Symbols.check_rounded, tone: AppChipTone.success),
      textScale: 2,
    );

    expect(tester.getSize(find.byIcon(Symbols.check_rounded)).width, AppChipMetrics.iconSize * 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a button icon When the text scale changes Then the icon follows', (tester) async {
    await _pump(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(label: 'Sync', icon: Symbols.sync_rounded, onPressed: () {}),
          AppButton(label: 'Open', size: AppButtonSize.sm, icon: Symbols.folder_open_rounded, onPressed: () {}),
        ],
      ),
      textScale: 2,
    );

    expect(tester.getSize(find.byIcon(Symbols.sync_rounded)).width, AppButtonMetrics.iconSizeMd * 2);
    expect(tester.getSize(find.byIcon(Symbols.folder_open_rounded)).width, AppButtonMetrics.iconSizeSm * 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an info icon When the text scale changes Then the icon follows', (tester) async {
    await _pump(
      tester,
      const SizedBox(
        width: 420,
        child: AppStatCard(label: 'database', value: '12.4 MB', tooltip: 'Stored in the database file.'),
      ),
      textScale: 2,
    );
    expect(tester.getSize(find.byIcon(Symbols.info_rounded)).width, 28);
    expect(tester.takeException(), isNull);

    await _pump(
      tester,
      SizedBox(
        width: 520,
        child: AppNumberField(
          label: 'min score',
          value: 0.7,
          min: 0.1,
          max: 0.95,
          tooltip: 'Technical explanation.',
          onChanged: (_) {},
        ),
      ),
      textScale: 2,
    );
    expect(tester.getSize(find.byIcon(Symbols.info_rounded)).width, AppNumberFieldMetrics.infoIconSize * 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given an icon-only button When the text scale changes Then the icon does not scale', (tester) async {
    await _pump(
      tester,
      AppIconButton(icon: Symbols.arrow_back_rounded, tooltip: 'Back', onPressed: () {}),
      textScale: 2,
    );

    expect(tester.getSize(find.byIcon(Symbols.arrow_back_rounded)).width, AppIconButtonMetrics.iconSize);
  });

  testWidgets('Given a number field When the text scale changes Then the value width follows', (tester) async {
    for (final scale in [1.0, 2.0]) {
      await _pump(
        tester,
        SizedBox(
          width: 520,
          child: AppNumberField(label: 'min score', value: 0.7, min: 0.1, max: 0.95, onChanged: (_) {}),
        ),
        textScale: scale,
      );

      expect(tester.getSize(find.byType(TextField)).width, closeTo(AppNumberFieldMetrics.valueWidth * scale, 0.1));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Given a narrow number field When it is laid out Then it stacks from its own available width', (
    tester,
  ) async {
    Future<void> pumpAt(double width, {bool? compact}) {
      return _pump(
        tester,
        SizedBox(
          width: width,
          child: AppNumberField(
            label: 'min score',
            value: 0.7,
            min: 0.1,
            max: 0.95,
            compact: compact,
            onChanged: (_) {},
          ),
        ),
      );
    }

    double fieldCenterY() => tester.getCenter(find.byType(TextField)).dy;
    double sliderCenterY() => tester.getCenter(find.byType(Slider)).dy;

    await pumpAt(AppNumberFieldMetrics.compactBreakpoint + 20);
    expect(sliderCenterY(), closeTo(fieldCenterY(), 0.01));

    await pumpAt(AppNumberFieldMetrics.compactBreakpoint - 20);
    expect(sliderCenterY(), greaterThan(fieldCenterY()));

    await pumpAt(800, compact: true);
    expect(sliderCenterY(), greaterThan(fieldCenterY()));

    await pumpAt(400, compact: false);
    expect(sliderCenterY(), closeTo(fieldCenterY(), 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a text scale When the number field is narrow Then its breakpoint scales', (tester) async {
    Future<double> sliderOffset(double textScale, double width) async {
      await _pump(
        tester,
        SizedBox(
          width: width,
          child: AppNumberField(label: 'min score', value: 0.7, min: 0.1, max: 0.95, onChanged: (_) {}),
        ),
        textScale: textScale,
      );
      return tester.getCenter(find.byType(Slider)).dy - tester.getCenter(find.byType(TextField)).dy;
    }

    final width = AppNumberFieldMetrics.compactBreakpoint + 40;
    expect(await sliderOffset(1, width), closeTo(0, 0.01));
    expect(await sliderOffset(2, width), greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a number field When it is laid out Then the label column grows between min and max', (
    tester,
  ) async {
    Future<double> labelColumnWidth(String label) async {
      await _pump(
        tester,
        SizedBox(
          width: 900,
          child: AppNumberField(label: label, value: 0.7, min: 0.1, max: 0.95, onChanged: (_) {}),
        ),
      );

      final fieldLeft = tester.getTopLeft(find.byType(AppNumberField)).dx;
      final controlLeft = tester.getTopLeft(find.byType(Slider)).dx;
      return controlLeft - fieldLeft - AppNumberFieldMetrics.inlineLabelGap;
    }

    expect(await labelColumnWidth('NMS'), closeTo(AppNumberFieldMetrics.labelMinWidth, 0.01));

    final longWidth = await labelColumnWidth('maximum allowed distance threshold for grouping faces');
    expect(longWidth, greaterThan(AppNumberFieldMetrics.labelMinWidth));
    expect(longWidth, lessThanOrEqualTo(AppNumberFieldMetrics.labelMaxWidth));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Given a single-character badge at scale 1.0 When it is built Then it stays square', (tester) async {
    await _pump(tester, const AppBadge(label: '4'));

    final size = tester.getSize(find.byType(AppBadge));
    expect(size.width, closeTo(AppBadgeMetrics.minSize, 0.01));
    expect(size.height, closeTo(AppBadgeMetrics.minSize, 0.01));
  });

  testWidgets('Given a text scale When the badge is built Then it scales without clipping', (tester) async {
    for (final scale in [1.3, 2.0]) {
      await _pump(tester, const AppBadge(label: '4'), textScale: scale);

      final size = tester.getSize(find.byType(AppBadge));
      expect(size.width, closeTo(AppBadgeMetrics.minSize * scale, 0.1));
      expect(size.height, closeTo(AppBadgeMetrics.minSize * scale, 0.1));
      expect(tester.getSize(find.text('4')).height, lessThanOrEqualTo(size.height));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Given a multi-character badge When it is built Then it grows into a pill', (tester) async {
    await _pump(tester, const AppBadge(label: '99+'), textScale: 2);

    final size = tester.getSize(find.byType(AppBadge));
    expect(size.width, greaterThan(size.height));
    expect(tester.getSize(find.text('99+')).width, lessThanOrEqualTo(size.width));
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, Widget child, {double textScale = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}
