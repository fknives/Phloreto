import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Loads the real Inter and Material Symbols fonts so goldens show glyphs.
Future<void> loadGoldenFonts() => _goldenFontsLoaded ??= _loadGoldenFonts();

Future<void>? _goldenFontsLoaded;

Future<void> _loadGoldenFonts() async {
  final inter = File('packages/phloreto_ui/assets/fonts/InterVariable.ttf').readAsBytesSync();
  final interLoader = FontLoader('packages/phloreto_ui/Inter')..addFont(Future.value(ByteData.sublistView(inter)));
  await interLoader.load();

  File? packageConfigFile;
  var directory = Directory.current;
  for (var depth = 0; depth < 6; depth++) {
    final candidate = File('${directory.path}/.dart_tool/package_config.json');
    if (candidate.existsSync()) {
      packageConfigFile = candidate;
      break;
    }
    directory = directory.parent;
  }
  if (packageConfigFile == null) return;

  final packageConfig = jsonDecode(packageConfigFile.readAsStringSync()) as Map<String, dynamic>;
  final packages = (packageConfig['packages'] as List<dynamic>).cast<Map<String, dynamic>>();
  final entry = packages.where((package) => package['name'] == 'material_symbols_icons').firstOrNull;
  if (entry == null) return;

  final root = Directory.fromUri(packageConfigFile.uri.resolve(entry['rootUri'] as String));
  final iconFile = File('${root.path}/lib/fonts/MaterialSymbolsRounded.ttf');
  if (!iconFile.existsSync()) return;

  final bytes = iconFile.readAsBytesSync();
  final data = Future.value(ByteData.sublistView(bytes));
  await (FontLoader('MaterialSymbolsRounded')..addFont(data)).load();
  await (FontLoader(
    'packages/material_symbols_icons/MaterialSymbolsRounded',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

/// Pumps a full-screen app for a golden, optionally precaching images first.
Future<void> pumpGoldenApp(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(1280, 800),
  ThemeData? theme,
  List<ImageProvider> precache = const [],
  GoRouter? router,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final effectiveTheme = theme ?? AppTheme.dark;

  if (precache.isNotEmpty) {
    await tester.pumpWidget(MaterialApp(theme: effectiveTheme, home: const SizedBox()));
    final context = tester.element(find.byType(SizedBox));
    await tester.runAsync(() async {
      for (final provider in precache) {
        await precacheImage(provider, context);
      }
    });
  }

  await tester.pumpWidget(
    router == null
        ? MaterialApp(debugShowCheckedModeBanner: false, theme: effectiveTheme, home: child)
        : MaterialApp.router(debugShowCheckedModeBanner: false, theme: effectiveTheme, routerConfig: router),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}
