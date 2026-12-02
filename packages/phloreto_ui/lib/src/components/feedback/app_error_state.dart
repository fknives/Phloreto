import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import '../../tokens/tokens.dart';
import '../buttons/app_button.dart';

enum AppErrorStateLayout { stacked, inline }

class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel,
    this.secondary,
  }) : layout = AppErrorStateLayout.stacked,
       assert(onRetry == null || retryLabel != null, 'retryLabel is required when onRetry is set');

  const AppErrorState.inline({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel,
    this.secondary,
  }) : layout = AppErrorStateLayout.inline,
       assert(onRetry == null || retryLabel != null, 'retryLabel is required when onRetry is set');

  final String title;
  final String message;
  final VoidCallback? onRetry;

  /// Label for the retry button. Required when [onRetry] is set.
  final String? retryLabel;
  final Widget? secondary;
  final AppErrorStateLayout layout;

  @override
  Widget build(BuildContext context) {
    return switch (layout) {
      AppErrorStateLayout.stacked => _buildStacked(context),
      AppErrorStateLayout.inline => _buildInline(context),
    };
  }

  Widget _buildStacked(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppStateMetrics.maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _ErrorIcon(
              size: AppStateMetrics.iconBoxSize,
              iconSize: AppStateMetrics.iconSize,
              radius: AppRadii.lgAll,
            ),
            const SizedBox(height: AppStateMetrics.iconTitleGap),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.typography.h3.copyWith(color: context.colors.text),
            ),
            const SizedBox(height: AppStateMetrics.titleMessageGap),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.typography.body.copyWith(color: context.colors.textMuted),
            ),
            if (_hasActions) ...[const SizedBox(height: AppStateMetrics.actionGap), _actions(WrapAlignment.center)],
          ],
        ),
      ),
    );
  }

  Widget _buildInline(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppStateMetrics.maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppStateMetrics.inlineIconGap,
              children: [
                const _ErrorIcon(
                  size: AppStateMetrics.inlineIconBoxSize,
                  iconSize: AppStateMetrics.inlineIconSize,
                  radius: AppRadii.smAll,
                ),
                Flexible(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: context.typography.h3.copyWith(color: context.colors.text),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppStateMetrics.inlineTitleMessageGap),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.typography.body.copyWith(color: context.colors.textMuted),
            ),
            if (_hasActions) ...[
              const SizedBox(height: AppStateMetrics.inlineActionGap),
              _actions(WrapAlignment.center),
            ],
          ],
        ),
      ),
    );
  }

  bool get _hasActions => onRetry != null || secondary != null;

  Widget _actions(WrapAlignment alignment) {
    return Wrap(
      alignment: alignment,
      spacing: AppStateMetrics.actionSpacing,
      runSpacing: AppStateMetrics.actionRunSpacing,
      children: [
        if (onRetry != null) AppButton(label: retryLabel!, onPressed: onRetry),
        ?secondary,
      ],
    );
  }
}

class _ErrorIcon extends StatelessWidget {
  const _ErrorIcon({required this.size, required this.iconSize, required this.radius});

  final double size;
  final double iconSize;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.colors.dangerWash,
        borderRadius: radius,
        border: Border.all(color: context.colors.dangerBorderSubtle),
      ),
      child: Icon(AppIcons.error, size: iconSize, color: context.colors.danger),
    );
  }
}
