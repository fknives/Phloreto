import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class ScreenPlaceholder extends StatelessWidget {
  const ScreenPlaceholder({
    super.key,
    required this.title,
    required this.round,
    this.message,
    this.icon = Symbols.construction_rounded,
  });

  final String title;
  final String round;
  final String? message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppPlaceholderMetrics.maxWidth),
        child: Padding(
          padding: const EdgeInsets.all(AppPlaceholderMetrics.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppPlaceholderMetrics.iconSize,
                height: AppPlaceholderMetrics.iconSize,
                decoration: BoxDecoration(
                  color: context.colors.primaryWash,
                  borderRadius: AppRadii.lgAll,
                  border: Border.all(color: context.colors.primaryBorderSubtle),
                ),
                child: Icon(icon, size: 28, color: context.colors.primary),
              ),
              const SizedBox(height: AppPlaceholderMetrics.iconTitleGap),
              Text(title, style: context.typography.h2.copyWith(color: context.colors.text)),
              const SizedBox(height: AppPlaceholderMetrics.titleMessageGap),
              Text(
                message ?? context.l.screenPlaceholderMessage,
                textAlign: TextAlign.center,
                style: context.typography.body.copyWith(color: context.colors.textMuted),
              ),
              const SizedBox(height: AppPlaceholderMetrics.roundGap),
              Text(round, style: context.typography.caps.copyWith(color: context.colors.textDim)),
            ],
          ),
        ),
      ),
    );
  }
}
