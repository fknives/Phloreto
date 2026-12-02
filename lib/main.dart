import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/error_handlers.dart';
import 'platform/app_log.dart';
import 'platform/image_cache.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers(appLog);
  appLog.info('app', 'Starting Phloreto on ${Platform.operatingSystem}');
  configureImageCache();
  runApp(PhloretoApp(log: appLog));
}
