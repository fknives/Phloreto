import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class PeopleEmpty extends StatelessWidget {
  const PeopleEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(Symbols.people_rounded, size: 32, color: context.colors.textDim),
              Text(
                context.l.noPeopleYetTitle,
                textAlign: TextAlign.center,
                style: context.typography.h3.copyWith(color: context.colors.text),
              ),
              Text(
                context.l.noPeopleYetBody,
                textAlign: TextAlign.center,
                style: context.typography.body.copyWith(color: context.colors.textMuted),
              ),
              const SizedBox(height: 4),
              AppButton(
                label: context.l.goToSync,
                icon: Symbols.sync_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: () => NavigationRoutes.toSync(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
