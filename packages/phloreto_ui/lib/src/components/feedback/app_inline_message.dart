import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class AppInlineMessage extends StaticAppInlineMessage {
  const AppInlineMessage({
    super.key,
    required super.message,
    super.tone,
    super.icon,
    super.showIcon,
    super.actions,
    required this.visible,
    this.childPadding = const EdgeInsetsGeometry.all(0),
    this.axis = Axis.vertical,
    this.duration = const Duration(milliseconds: 200),
  });

  final bool visible;
  final EdgeInsetsGeometry childPadding;
  final Axis axis;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedReveal(
      show: visible,
      childEdgeInsets: childPadding,
      axis: axis,
      duration: duration,
      child: super.build(context),
    );
  }
}

/// Inline status block used for notices, success and failure feedback.
///
/// The copy is supplied by the caller; the tone selects the icon and colours.
/// Optional [actions] wrap below the message on narrow widths.
class StaticAppInlineMessage extends StatelessWidget {
  const StaticAppInlineMessage({
    super.key,
    required this.message,
    this.tone = AppInlineMessageTone.info,
    this.icon,
    this.showIcon = true,
    this.actions = const [],
  });

  final String message;
  final AppInlineMessageTone tone;

  /// Overrides the tone's default icon.
  final IconData? icon;

  /// Set false for the icon-free variant.
  final bool showIcon;

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final spec = AppInlineMessageStyles.of(context).specFor(tone);
    final defaultIcon = switch (tone) {
      AppInlineMessageTone.info => AppIcons.info,
      AppInlineMessageTone.success => AppIcons.checkCircle,
      AppInlineMessageTone.warning => AppIcons.warning,
      AppInlineMessageTone.danger => AppIcons.error,
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: AppInlineMessageMetrics.padding,
        decoration: BoxDecoration(
          color: spec.background,
          border: Border.all(color: spec.border),
          borderRadius: AppRadii.smAll,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppInlineMessageMetrics.messageActionGap,
          runSpacing: AppInlineMessageMetrics.messageActionRunGap,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppInlineMessageMetrics.messageMaxWidth),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppInlineMessageMetrics.iconGap,
                children: [
                  if (showIcon)
                    Icon(icon ?? defaultIcon, size: AppInlineMessageMetrics.iconSize, color: spec.foreground),
                  Flexible(child: Text(message, style: spec.messageStyle)),
                ],
              ),
            ),
            if (actions.isNotEmpty)
              Wrap(
                spacing: AppInlineMessageMetrics.actionGap,
                runSpacing: AppInlineMessageMetrics.actionRunGap,
                children: actions,
              ),
          ],
        ),
      ),
    );
  }
}
