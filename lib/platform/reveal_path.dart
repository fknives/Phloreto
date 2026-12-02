import 'dart:io';

import 'package:flutter/foundation.dart';

/// Platform action that reveals an absolute path in the file manager.
typedef RevealPathAction = Future<void> Function(String absolutePath);

/// Reveals [absolutePath] in the platform file manager.
Future<void> revealPath(String absolutePath) async {
  if (Platform.isMacOS) {
    await Process.run('open', ['-R', absolutePath]);
    return;
  }
  if (Platform.isWindows) {
    await Process.run('explorer', windowsRevealArguments(absolutePath));
    return;
  }

  // Linux file managers do not agree on a "select this file" flag.
  // Opening the containing folder is the portable behaviour.
  final parent = File(absolutePath).parent.path;
  await Process.run('xdg-open', [parent]);
}

/// Arguments for `explorer.exe /select,`.
///
/// Explorer parses `/select,<path>` itself and rejects forward slashes,
/// so a mixed path like `C:\Pictures/sub/a.jpg` silently opens a generic window instead of the target file.
/// The path stays a separate argument so Windows quotes it correctly when it contains spaces.
@visibleForTesting
List<String> windowsRevealArguments(String absolutePath) => ['/select,', absolutePath.replaceAll('/', r'\')];
