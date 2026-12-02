import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Loads the app version from the platform's app metadata.
class VersionCubit extends Cubit<String> {
  VersionCubit() : super('dev') {
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!isClosed) emit(format(info.version));
    } on Object {
      // Keep the "dev" fallback when platform metadata is unavailable.
    }
  }

  /// Formats [version] as shown in the rail, falling back to `dev` when it is missing or malformed.
  static String format(String? version) {
    final trimmed = version?.trim();
    if (trimmed == null || trimmed.isEmpty) return 'dev';
    return 'v$trimmed';
  }
}
