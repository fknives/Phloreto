import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class FileImageResolver implements ImageResolver {
  const FileImageResolver({required String Function() folderPath}) : _folderPath = folderPath;

  final String Function() _folderPath;

  @override
  ImageProvider resolve(String relativePath) {
    final folderPath = _folderPath();
    if (folderPath.isEmpty) {
      throw StateError('Cannot resolve an image without an open library.');
    }
    return FileImage(File(_join(folderPath, relativePath)));
  }

  String _join(String folder, String relative) {
    if (folder.endsWith('/') || folder.endsWith(r'\')) return '$folder$relative';
    return '$folder/$relative';
  }
}
