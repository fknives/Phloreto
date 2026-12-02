import 'package:flutter/material.dart';

import '../../brand/brand.dart';
import '../../tokens/tokens.dart';
import '../feedback/app_tooltip.dart';
import 'app_button_styles.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.icon,
    this.loading = false,
    this.expanded = false,
    this.autofocus = false,
    this.tooltip,
    this.focusNode,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool loading;
  final bool expanded;
  final bool autofocus;
  final String? tooltip;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final spec = AppButtonStyles.of(context).specFor(variant, size);
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppButtonMetrics.iconGap,
      children: [
        if (loading) ...[
          PetalSpinner.inherit(size: spec.iconSize, scaleWithText: true),
        ] else if (icon != null) ...[
          Icon(icon, size: spec.iconSize, applyTextScaling: true),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );

    final button = switch (spec.kind) {
      AppButtonKind.filled => FilledButton(
        onPressed: enabled ? onPressed : null,
        autofocus: autofocus,
        focusNode: focusNode,
        style: spec.style,
        child: child,
      ),
      AppButtonKind.outlined => OutlinedButton(
        onPressed: enabled ? onPressed : null,
        autofocus: autofocus,
        focusNode: focusNode,
        style: spec.style,
        child: child,
      ),
      AppButtonKind.text => TextButton(
        onPressed: enabled ? onPressed : null,
        autofocus: autofocus,
        focusNode: focusNode,
        style: spec.style,
        child: child,
      ),
    };

    final wrapped = expanded ? SizedBox(width: double.infinity, child: button) : button;
    final tooltip = this.tooltip;
    return tooltip == null ? wrapped : AppTooltip(message: tooltip, child: wrapped);
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.variant = AppButtonVariant.secondary,
    this.iconSize = AppIconButtonMetrics.iconSize,
    this.tapTargetSize,
    this.focusNode,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final double iconSize;
  final MaterialTapTargetSize? tapTargetSize;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final spec = AppButtonStyles.of(context).specFor(variant, AppButtonSize.md);
    final style = spec.style.copyWith(
      padding: WidgetStatePropertyAll(EdgeInsets.all(AppIconButtonMetrics.padding)),
      minimumSize: WidgetStatePropertyAll(Size.square(AppIconButtonMetrics.minimumSize)),
      tapTargetSize: tapTargetSize,
    );

    return AppTooltip(
      message: tooltip,
      // Icon-only controls stay fixed: there is no label to stay proportional to.
      child: IconButton(
        focusNode: focusNode,
        onPressed: onPressed,
        icon: Icon(icon, size: iconSize),
        style: style,
      ),
    );
  }
}
