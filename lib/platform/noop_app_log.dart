import 'package:phloreto/platform/app_log.dart';

class NoopAppLog implements AppLog {
  const NoopAppLog();

  @override
  void bindDirectory(String directoryPath) {}

  @override
  void error(String tag, String message, {Object? error, StackTrace? stackTrace, String? context}) {}

  @override
  void info(String tag, String message) {}

  @override
  void unbind() {}
}
