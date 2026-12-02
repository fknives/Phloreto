import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import '../../tokens/tokens.dart';
import '../buttons/app_button.dart';

class AppTitleBar extends StatelessWidget {
  const AppTitleBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.onBack,
    this.backTooltip,
    this.leading,
    this.actions = const [],
    this.padding = const EdgeInsets.symmetric(horizontal: AppTitleBarMetrics.horizontalPadding),
    this.centerContent = true,
  }) : assert(onBack == null || backTooltip != null, 'backTooltip is required when onBack is set');

  final String title;

  /// Replaces the title text when the screen needs an interactive title,
  /// such as the person screen's inline rename field.
  final Widget? titleWidget;

  final VoidCallback? onBack;

  /// Tooltip for the back button. Required when [onBack] is set.
  final String? backTooltip;

  final Widget? leading;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;

  /// Centers the leading/title content vertically within the bar.
  ///
  /// The back button and actions always keep the same top padding.
  /// Set this to false for tall headers whose content starts at the top.
  final bool centerContent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.titleBarHeight),
            child: Padding(
              padding: padding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppTitleBarMetrics.horizontalGap,
                children: [
                  if (onBack != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppTitleBarMetrics.chromeTopInset),
                      child: Padding(
                        padding: const EdgeInsets.all(AppTitleBarMetrics.actionPadding),
                        child: AppIconButton(
                          icon: AppIcons.arrowBack,
                          tooltip: backTooltip ?? '',
                          onPressed: onBack,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  Expanded(child: _content(context, colors)),
                  if (actions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppTitleBarMetrics.chromeTopInset),
                      child: Wrap(
                        spacing: AppTitleBarMetrics.actionSpacing,
                        crossAxisAlignment: WrapCrossAlignment.start,
                        children: [
                          for (final action in actions)
                            Padding(
                              padding: const EdgeInsets.all(AppTitleBarMetrics.actionPadding),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: AppTitleBarMetrics.controlSize),
                                  child: (action),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, AppColors colors) {
    final row = Row(
      crossAxisAlignment: centerContent ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      spacing: AppTitleBarMetrics.leadingGap,
      children: [
        ?leading,
        Expanded(
          child:
              titleWidget ??
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typography.h3.copyWith(color: colors.text),
              ),
        ),
      ],
    );

    if (!centerContent) return row;

    return IntrinsicHeight(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.titleBarHeight),
        child: Center(child: row),
      ),
    );
  }
}
