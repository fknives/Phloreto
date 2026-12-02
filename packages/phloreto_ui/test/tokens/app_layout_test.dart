import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../helpers.dart';

void main() {
  group('breakpoints', () {
    test('Given the verified widths When they are classified Then each gets the expected width class', () {
      expect(AppBreakpoints.widthClass(720), AppWidthClass.compact);
      expect(AppBreakpoints.widthClass(899), AppWidthClass.compact);
      expect(AppBreakpoints.widthClass(900), AppWidthClass.medium);
      expect(AppBreakpoints.widthClass(1024), AppWidthClass.medium);
      expect(AppBreakpoints.widthClass(1200), AppWidthClass.expanded);
      expect(AppBreakpoints.widthClass(1520), AppWidthClass.wide);
    });
  });

  group('layout', () {
    test('Given a width class When layout is selected Then it returns the shared instance', () {
      expect(AppLayout.forWidth(720), same(AppLayout.compact));
      expect(AppLayout.forWidth(900), same(AppLayout.medium));
      expect(AppLayout.forWidth(1200), same(AppLayout.expanded));
      expect(AppLayout.forWidth(1520), same(AppLayout.wide));
    });

    test('Given the four layouts Then their agreed responsive values are preserved', () {
      expect(AppLayout.compact.pagePadding, 16);
      expect(AppLayout.medium.pagePadding, 24);
      expect(AppLayout.expanded.pagePadding, 32);
      expect(AppLayout.wide.pagePadding, 32);

      expect(AppLayout.compact.railWidth, 64);
      expect(AppLayout.medium.railWidth, 236);
      expect(AppLayout.expanded.railWidth, 236);
      expect(AppLayout.wide.railWidth, 236);

      expect(AppLayout.compact.photoColumns, 1);
      expect(AppLayout.medium.photoColumns, 2);
      expect(AppLayout.expanded.photoColumns, 3);
      expect(AppLayout.wide.photoColumns, 4);

      for (final layout in [AppLayout.compact, AppLayout.medium, AppLayout.expanded, AppLayout.wide]) {
        expect(layout.cardPadding, 16);
        expect(layout.sectionGap, 24);
        expect(layout.gridGap, 14);
      }
    });
  });

  test('Given each layout When compactness is queried Then only compact is compact', () {
    expect(AppLayout.compact.isCompact, isTrue);
    expect(AppLayout.medium.isCompact, isFalse);
    expect(AppLayout.expanded.isCompact, isFalse);
    expect(AppLayout.wide.isCompact, isFalse);
  });

  testWidgets('Given a compact context When layout helpers are read Then they match the width class', (tester) async {
    late AppLayout layout;
    late bool isCompact;
    late double pagePadding;
    late BuildContext builtContext;

    await tester.binding.setSurfaceSize(const Size(720, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpUi(
      tester,
      Builder(
        builder: (context) {
          builtContext = context;
          layout = context.layout;
          isCompact = context.isCompact;
          pagePadding = context.pagePadding;
          return const SizedBox();
        },
      ),
    );

    expect(layout, same(AppLayout.compact));
    expect(isCompact, isTrue);
    expect(AppBreakpoints.isCompact(builtContext), isTrue);
    expect(pagePadding, AppLayout.compact.pagePadding);
  });
}
