import 'package:flutter/widgets.dart';

enum AppWidthClass { compact, medium, expanded, wide }

abstract final class AppBreakpoints {
  /// Below this the rail collapses and Photos uses one column.
  static const double compact = 900;

  /// Full rail, two photo columns.
  static const double medium = 1200;

  /// Full rail, three photo columns.
  static const double expanded = 1520;

  /// Verified minimum window.
  static const Size minimumWindow = Size(720, 480);

  static const Size initialWindow = Size(1280, 800);

  static AppWidthClass widthClass(double width) {
    if (width < compact) return AppWidthClass.compact;
    if (width < medium) return AppWidthClass.medium;
    if (width < expanded) return AppWidthClass.expanded;
    return AppWidthClass.wide;
  }

  static AppWidthClass of(BuildContext context) => widthClass(MediaQuery.sizeOf(context).width);

  static bool isCompact(BuildContext context) => widthClass(MediaQuery.sizeOf(context).width) == AppWidthClass.compact;
}
