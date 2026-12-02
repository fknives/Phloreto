import 'dart:developer' as developer;

import 'package:logging/logging.dart';

bool _configured = false;

/// Routes `package:logging` records to `dart:developer`.
void configureStorageLogging({Level level = Level.INFO}) {
  if (_configured) return;
  _configured = true;

  Logger.root.level = level;
  Logger.root.onRecord.listen((record) {
    developer.log(
      record.message,
      time: record.time,
      sequenceNumber: record.sequenceNumber,
      level: record.level.value,
      name: record.loggerName,
      error: record.error,
      stackTrace: record.stackTrace,
      zone: record.zone,
    );
  });
}
