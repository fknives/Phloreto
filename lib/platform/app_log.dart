import 'dart:io';

/// Name of the log file inside a library's `.phloreto` folder.
const String appLogFileName = 'phloreto.log';

/// Rotate the log once it grows past this size; one `.1` backup is kept.
const int appLogMaxBytes = 2 * 1024 * 1024;

/// Lines kept in memory while no library is open.
const int appLogMaxBufferedLines = 200;

/// App-wide log shared by the crash handlers and the library session.
final AppLog appLog = AppLog();

/// Best-effort, append-only log for the running app.
///
/// The log only has a file target while a library is open,
/// so lines written before that are buffered and flushed into the first library's `.phloreto/phloreto.log`.
class AppLog {
  AppLog({int maxBytes = appLogMaxBytes, int maxBufferedLines = appLogMaxBufferedLines, DateTime Function()? clock})
    : _maxBytes = maxBytes,
      _maxBufferedLines = maxBufferedLines,
      _clock = clock ?? DateTime.now;

  final int _maxBytes;
  final int _maxBufferedLines;
  final DateTime Function() _clock;

  final List<String> _buffer = [];
  File? _file;
  String? _boundDirectory;

  /// Starts writing to `<directoryPath>/phloreto.log`, creating the folder when its parent exists.
  ///
  /// The parent must already exist.
  /// Calling it again with the same folder is a no-op.
  void bindDirectory(String directoryPath) {
    if (_boundDirectory == directoryPath && _file != null) return;
    try {
      final directory = Directory(directoryPath);
      if (!directory.parent.existsSync()) return;
      directory.createSync(recursive: true);
      final file = File('${directory.path}/$appLogFileName');
      _file = file;
      _boundDirectory = directoryPath;
      _rotateIfNeeded(file);
      _append(file, _headerLine());
      _flushBuffer(file);
    } catch (_) {
      _file = null;
      _boundDirectory = null;
    }
  }

  /// Stops writing to the current file; later lines are buffered again.
  void unbind() {
    _file = null;
    _boundDirectory = null;
  }

  void info(String tag, String message) => _write('INFO', tag, message);

  void error(String tag, String message, {Object? error, StackTrace? stackTrace, String? context}) {
    _write('ERROR', tag, message, error: error, stackTrace: stackTrace, context: context);
  }

  void _write(String level, String tag, String message, {Object? error, StackTrace? stackTrace, String? context}) {
    final line = _format(level, tag, message, error: error, stackTrace: stackTrace, context: context);
    final file = _file;
    if (file == null) {
      _bufferLine(line);
      return;
    }
    try {
      _rotateIfNeeded(file);
      _append(file, line);
    } catch (_) {
      _file = null;
      _boundDirectory = null;
      _bufferLine(line);
    }
  }

  void _bufferLine(String line) {
    _buffer.add(line);
    if (_buffer.length > _maxBufferedLines) _buffer.removeAt(0);
  }

  void _flushBuffer(File file) {
    if (_buffer.isEmpty) return;
    try {
      _append(file, '--- ${_buffer.length} line(s) buffered before the library was opened ---\n');
      for (final line in _buffer) {
        _append(file, line);
      }
      _buffer.clear();
    } catch (_) {
      _file = null;
      _boundDirectory = null;
    }
  }

  void _rotateIfNeeded(File file) {
    try {
      if (!file.existsSync() || file.lengthSync() <= _maxBytes) return;
      final backup = File('${file.path}.1');
      if (backup.existsSync()) backup.deleteSync();
      file.renameSync(backup.path);
    } catch (_) {
      // Rotation is best effort; keep appending to the current file.
    }
  }

  void _append(File file, String line) {
    file.writeAsStringSync(line, mode: FileMode.append, flush: true);
  }

  String _headerLine() {
    return '=== ${_clock().toIso8601String()} | ${Platform.operatingSystem} '
        '${Platform.operatingSystemVersion} | ${Platform.version} ===\n';
  }

  String _format(String level, String tag, String message, {Object? error, StackTrace? stackTrace, String? context}) {
    final line = StringBuffer('${_clock().toIso8601String()} $level [$tag] $message');
    if (context != null && context.isNotEmpty) line.write(' ($context)');
    if (error != null) line.write('\n  error: $error');
    if (stackTrace != null) line.write('\n  stack: ${stackTrace.toString().trimRight()}');
    line.write('\n');
    return line.toString();
  }
}
