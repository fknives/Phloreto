import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../domain/failures.dart';
import 'en.dart';
import 'hu.dart';

export 'en.dart';
export 'hu.dart';

class LanguageDelegate extends LocalizationsDelegate<En> {
  const LanguageDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en' || locale.languageCode == 'hu';

  @override
  Future<En> load(Locale locale) {
    return SynchronousFuture(locale.languageCode == 'hu' ? const Hu() : const En());
  }

  @override
  bool shouldReload(covariant LanguageDelegate old) => false;
}

extension AppFailureLanguage on AppFailure {
  String message(En l) => l.failureMessage(reason);
}

extension LanguageBuildContext on BuildContext {
  En get l => Localizations.of<En>(this, En) ?? const En();
}
