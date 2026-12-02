import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Empty gallery state; the person header stays above it.
class PersonEmptyGallery extends StatelessWidget {
  const PersonEmptyGallery({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppPersonMetrics.emptyMaxWidth),
        child: Padding(
          padding: const EdgeInsets.all(AppPersonMetrics.emptyPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppPersonMetrics.emptyIconBoxSize,
                height: AppPersonMetrics.emptyIconBoxSize,
                decoration: BoxDecoration(
                  color: context.colors.primaryWash,
                  borderRadius: AppRadii.lgAll,
                  border: Border.all(color: context.colors.primaryBorderSubtle),
                ),
                child: Icon(
                  Symbols.photo_library_rounded,
                  size: AppPersonMetrics.emptyIconSize,
                  color: context.colors.primary,
                ),
              ),
              const SizedBox(height: AppPersonMetrics.emptyIconTitleGap),
              Text(
                context.l.noImagesYetTitle,
                textAlign: TextAlign.center,
                style: context.typography.h3.copyWith(color: context.colors.text),
              ),
              const SizedBox(height: AppPersonMetrics.emptyTitleMessageGap),
              Text(
                context.l.noImagesYetBody,
                textAlign: TextAlign.center,
                style: context.typography.body.copyWith(color: context.colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
