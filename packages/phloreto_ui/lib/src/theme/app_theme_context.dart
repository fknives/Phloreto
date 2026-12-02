import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

extension AppThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;

  AppTypography get typography => Theme.of(this).extension<AppTypography>()!;

  AppLayout get layout => AppLayout.of(this);

  AppWidthClass get widthClass => AppBreakpoints.of(this);

  bool get isCompact => widthClass == AppWidthClass.compact;

  double get pagePadding => layout.pagePadding;
}
