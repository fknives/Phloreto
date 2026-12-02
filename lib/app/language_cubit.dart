import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The selected app locale, or null to follow the system locale.
class LanguageCubit extends Cubit<Locale?> {
  LanguageCubit([super.initial]);

  void cycle() {
    emit(switch (state?.languageCode) {
      null => const Locale('en'),
      'en' => const Locale('hu'),
      _ => null,
    });
  }

  void set(Locale? locale) => emit(locale);
}
