import 'package:flutter/widgets.dart';

import 'app_breakpoints.dart';

/// Responsive page-level layout metrics.
///
/// One immutable instance exists per width class. `of(context)` returns the shared instance.
@immutable
class AppLayout {
  const AppLayout({
    required this.widthClass,
    required this.pagePadding,
    required this.cardPadding,
    required this.sectionGap,
    required this.gridGap,
    required this.photoColumns,
    required this.railWidth,
    required this.pickerPaneMaxWidth,
    required this.formMaxWidth,
    required this.formStackBreakpoint,
  });

  final AppWidthClass widthClass;
  final double pagePadding;
  final double cardPadding;
  final double sectionGap;
  final double gridGap;
  final int photoColumns;
  final double railWidth;

  /// Maximum width of the two-pane picker bodies (reassign, merge).
  final double pickerPaneMaxWidth;

  /// Maximum width of the new-person form body.
  final double formMaxWidth;

  /// Below this window width the form stacks the preview above the fields.
  final double formStackBreakpoint;

  bool get isCompact => widthClass == AppWidthClass.compact;

  static const compact = AppLayout(
    widthClass: AppWidthClass.compact,
    pagePadding: 16,
    cardPadding: 16,
    sectionGap: 24,
    gridGap: 14,
    photoColumns: 1,
    railWidth: 64,
    pickerPaneMaxWidth: 800,
    formMaxWidth: 700,
    formStackBreakpoint: 760,
  );

  static const medium = AppLayout(
    widthClass: AppWidthClass.medium,
    pagePadding: 24,
    cardPadding: 16,
    sectionGap: 24,
    gridGap: 14,
    photoColumns: 2,
    railWidth: 236,
    pickerPaneMaxWidth: 800,
    formMaxWidth: 700,
    formStackBreakpoint: 760,
  );

  static const expanded = AppLayout(
    widthClass: AppWidthClass.expanded,
    pagePadding: 32,
    cardPadding: 16,
    sectionGap: 24,
    gridGap: 14,
    photoColumns: 3,
    railWidth: 236,
    pickerPaneMaxWidth: 800,
    formMaxWidth: 700,
    formStackBreakpoint: 760,
  );

  static const wide = AppLayout(
    widthClass: AppWidthClass.wide,
    pagePadding: 32,
    cardPadding: 16,
    sectionGap: 24,
    gridGap: 14,
    photoColumns: 4,
    railWidth: 236,
    pickerPaneMaxWidth: 800,
    formMaxWidth: 700,
    formStackBreakpoint: 760,
  );

  static AppLayout forWidthClass(AppWidthClass widthClass) {
    return switch (widthClass) {
      AppWidthClass.compact => compact,
      AppWidthClass.medium => medium,
      AppWidthClass.expanded => expanded,
      AppWidthClass.wide => wide,
    };
  }

  static AppLayout forWidth(double width) => forWidthClass(AppBreakpoints.widthClass(width));

  static AppLayout of(BuildContext context) => forWidth(MediaQuery.sizeOf(context).width);
}
