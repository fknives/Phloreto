import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

Future<void> pumpUi(WidgetTester tester, Widget child, {ThemeData? theme, double textScale = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.dark,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: app!,
      ),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

/// Loads the real Inter and Material Symbols fonts so goldens show glyphs instead of test blocks.
Future<void> loadFonts() async {
  final inter = File('assets/fonts/InterVariable.ttf').readAsBytesSync();
  await (FontLoader('packages/phloreto_ui/Inter')..addFont(Future.value(ByteData.sublistView(inter)))).load();

  final symbols = _symbolFontFile();
  if (symbols == null) return;

  final bytes = symbols.readAsBytesSync();
  await (FontLoader('MaterialSymbolsRounded')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  await (FontLoader(
    'packages/material_symbols_icons/MaterialSymbolsRounded',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

/// Resolves `material_symbols_icons` from the workspace package config, if present.
File? _symbolFontFile() {
  var directory = Directory.current;
  for (var depth = 0; depth < 6; depth++) {
    final configFile = File('${directory.path}/.dart_tool/package_config.json');
    if (configFile.existsSync()) {
      final config = jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>;
      final packages = (config['packages'] as List<dynamic>).cast<Map<String, dynamic>>();
      final entry = packages.where((package) => package['name'] == 'material_symbols_icons').firstOrNull;
      if (entry == null) return null;

      final root = Directory.fromUri(configFile.uri.resolve(entry['rootUri'] as String));
      final font = File('${root.path}/lib/fonts/MaterialSymbolsRounded.ttf');
      return font.existsSync() ? font : null;
    }
    directory = directory.parent;
  }
  return null;
}
