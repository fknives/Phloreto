import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../app/language/language.dart';
import '../../app/language_cubit.dart';

/// Tooltip for the current language choice.
String languageLabel(En l, Locale? locale) {
  if (locale == null) return l.languageSystem;
  return locale.languageCode == 'hu' ? l.languageHungarian : l.languageEnglish;
}

/// Ghost icon button that cycles system → English → Hungarian → system.
///
/// Renders nothing when no [LanguageCubit] is available,
/// so previews can use their own localization addon without an app-level language state.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LanguageCubit?>();
    if (cubit == null) return const SizedBox.shrink();

    return BlocBuilder<LanguageCubit, Locale?>(
      builder: (context, locale) => AppIconButton(
        icon: Symbols.translate_rounded,
        tooltip: languageLabel(context.l, locale),
        variant: AppButtonVariant.ghost,
        onPressed: cubit.cycle,
      ),
    );
  }
}
