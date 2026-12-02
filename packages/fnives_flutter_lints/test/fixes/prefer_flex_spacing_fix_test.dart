// The reflective test runner discovers methods by their `test_` prefix.
// ignore_for_file: non_constant_identifier_names

import 'dart:io';

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:dart_style/dart_style.dart';
import 'package:fnives_flutter_lints/src/fixes/prefer_flex_spacing_fix.dart';
import 'package:fnives_flutter_lints/src/rules/prefer_flex_spacing.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferFlexSpacingFixTest);
  });
}

@reflectiveTest
class PreferFlexSpacingFixTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = PreferFlexSpacingRule();
    super.setUp();
  }

  Future<void> test_rowFixes() async {
    final actual = await _applyFixes(_rowBefore);
    expect(_formatter.format(actual), _formatter.format(_rowAfter.readAsStringSync()));
  }

  Future<void> test_columnFixes() async {
    final actual = await _applyFixes(_columnBefore);
    expect(_formatter.format(actual), _formatter.format(_columnAfter.readAsStringSync()));
  }

  Future<String> _applyFixes(File fixture) async {
    final source = fixture.readAsStringSync();
    newFile(testFilePath, source);
    result = await resolveFile(testFilePath);

    final diagnostics = result.diagnostics
        .where((diagnostic) => diagnostic.diagnosticCode == PreferFlexSpacingRule.code)
        .toList();
    final library = await result.session.getResolvedLibrary(testFilePath);
    if (library is! ResolvedLibraryResult) {
      fail('Expected a resolved library for $testFilePath');
    }

    final builder = ChangeBuilder(session: result.session);
    for (final diagnostic in diagnostics) {
      final context = CorrectionProducerContext.createResolved(
        libraryResult: library,
        unitResult: result,
        diagnostic: diagnostic,
        selectionOffset: diagnostic.offset,
        selectionLength: diagnostic.length,
      );
      await PreferFlexSpacingFix(context: context).compute(builder);
    }

    final edits = [for (final fileEdit in builder.sourceChange.edits) ...fileEdit.edits]
      ..sort((a, b) => b.offset.compareTo(a.offset));

    var actual = source;
    for (final edit in edits) {
      actual = actual.replaceRange(edit.offset, edit.offset + edit.length, edit.replacement);
    }
    return actual;
  }
}

final _rowBefore = File('test/fixtures/prefer_flex_spacing_row_cases.dart');
final _columnBefore = File('test/fixtures/prefer_flex_spacing_column_cases.dart');
final _rowAfter = File('test/fixtures/fixes/prefer_flex_spacing_row_after.dart');
final _columnAfter = File('test/fixtures/fixes/prefer_flex_spacing_column_after.dart');
final _formatter = DartFormatter(pageWidth: 120, languageVersion: DartFormatter.latestLanguageVersion);
