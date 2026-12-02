// The reflective test runner discovers methods by their `test_` prefix.
// ignore_for_file: non_constant_identifier_names

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart' show parseString;
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:fnives_flutter_lints/src/rules/prefer_flex_spacing.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferFlexSpacingTest);
  });
}

@reflectiveTest
class PreferFlexSpacingTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = PreferFlexSpacingRule();
    super.setUp();
  }

  Future<void> test_row_flatUniformGap() async {
    await _expectLint(_rowFixture, 'flatUniformGap');
  }

  Future<void> test_row_flatNoGap() async {
    await _expectNoLint(_rowFixture, 'flatNoGap');
  }

  Future<void> test_row_flatDifferentGaps() async {
    await _expectNoLint(_rowFixture, 'flatDifferentGaps');
  }

  Future<void> test_row_conditionalSpreadWithTrailingGap() async {
    await _expectLint(_rowFixture, 'conditionalSpreadWithTrailingGap');
  }

  Future<void> test_row_conditionalSpreadWithoutFollowingChild() async {
    await _expectNoLint(_rowFixture, 'conditionalSpreadWithoutFollowingChild');
  }

  Future<void> test_row_conditionalGapOnly() async {
    await _expectNoLint(_rowFixture, 'conditionalGapOnly');
  }

  Future<void> test_row_leadingGap() async {
    await _expectNoLint(_rowFixture, 'leadingGap');
  }

  Future<void> test_row_trailingGap() async {
    await _expectNoLint(_rowFixture, 'trailingGap');
  }

  Future<void> test_row_existingSpacing() async {
    await _expectNoLint(_rowFixture, 'existingSpacing');
  }

  Future<void> test_row_crossAxisHeight() async {
    await _expectNoLint(_rowFixture, 'crossAxisHeight');
  }

  Future<void> test_row_crossAxisSize() async {
    await _expectNoLint(_rowFixture, 'crossAxisSize');
  }

  Future<void> test_row_infiniteSize() async {
    await _expectNoLint(_rowFixture, 'infiniteSize');
  }

  Future<void> test_row_sizedBoxWithChild() async {
    await _expectNoLint(_rowFixture, 'sizedBoxWithChild');
  }

  Future<void> test_row_multipleUniformGaps() async {
    await _expectLint(_rowFixture, 'multipleUniformGaps');
  }

  Future<void> test_row_conditionalGapBeforeConditionalChild() async {
    await _expectLint(_rowFixture, 'conditionalGapBeforeConditionalChild');
  }

  Future<void> test_row_conditionalSpreadInMiddleWithoutLeadingGap() async {
    await _expectNoLint(_rowFixture, 'conditionalSpreadInMiddleWithoutLeadingGap');
  }

  Future<void> test_row_conditionalSpreadInMiddleWithLeadingGap() async {
    await _expectLint(_rowFixture, 'conditionalSpreadInMiddleWithLeadingGap');
  }

  Future<void> test_row_multipleConditionalSpreads() async {
    await _expectLint(_rowFixture, 'multipleConditionalSpreads');
  }

  Future<void> test_row_conditionalMultiChildSpread() async {
    await _expectLint(_rowFixture, 'conditionalMultiChildSpread');
  }

  Future<void> test_row_conditionalMultiChildSpreadWithoutTrailingGap() async {
    await _expectNoLint(_rowFixture, 'conditionalMultiChildSpreadWithoutTrailingGap');
  }

  Future<void> test_row_ifElseBranches() async {
    await _expectLint(_rowFixture, 'ifElseBranches');
  }

  Future<void> test_row_ifElseBranchesWithMissingGap() async {
    await _expectNoLint(_rowFixture, 'ifElseBranchesWithMissingGap');
  }

  Future<void> test_row_conditionalGroupWithChildAndNoGap() async {
    await _expectNoLint(_rowFixture, 'conditionalGroupWithChildAndNoGap');
  }

  Future<void> test_column_flatUniformGap() async {
    await _expectLint(_columnFixture, 'flatUniformGap');
  }

  Future<void> test_column_flatNoGap() async {
    await _expectNoLint(_columnFixture, 'flatNoGap');
  }

  Future<void> test_column_flatDifferentGaps() async {
    await _expectNoLint(_columnFixture, 'flatDifferentGaps');
  }

  Future<void> test_column_conditionalSpreadWithTrailingGap() async {
    await _expectLint(_columnFixture, 'conditionalSpreadWithTrailingGap');
  }

  Future<void> test_column_conditionalSpreadWithoutFollowingChild() async {
    await _expectNoLint(_columnFixture, 'conditionalSpreadWithoutFollowingChild');
  }

  Future<void> test_column_conditionalGapOnly() async {
    await _expectNoLint(_columnFixture, 'conditionalGapOnly');
  }

  Future<void> test_column_leadingGap() async {
    await _expectNoLint(_columnFixture, 'leadingGap');
  }

  Future<void> test_column_trailingGap() async {
    await _expectNoLint(_columnFixture, 'trailingGap');
  }

  Future<void> test_column_existingSpacing() async {
    await _expectNoLint(_columnFixture, 'existingSpacing');
  }

  Future<void> test_column_crossAxisWidth() async {
    await _expectNoLint(_columnFixture, 'crossAxisWidth');
  }

  Future<void> test_column_crossAxisSize() async {
    await _expectNoLint(_columnFixture, 'crossAxisSize');
  }

  Future<void> test_column_infiniteSize() async {
    await _expectNoLint(_columnFixture, 'infiniteSize');
  }

  Future<void> test_column_sizedBoxWithChild() async {
    await _expectNoLint(_columnFixture, 'sizedBoxWithChild');
  }

  Future<void> test_column_multipleUniformGaps() async {
    await _expectLint(_columnFixture, 'multipleUniformGaps');
  }

  Future<void> test_column_conditionalGapBeforeConditionalChild() async {
    await _expectLint(_columnFixture, 'conditionalGapBeforeConditionalChild');
  }

  Future<void> test_column_conditionalSpreadInMiddleWithoutLeadingGap() async {
    await _expectNoLint(_columnFixture, 'conditionalSpreadInMiddleWithoutLeadingGap');
  }

  Future<void> test_column_conditionalSpreadInMiddleWithLeadingGap() async {
    await _expectLint(_columnFixture, 'conditionalSpreadInMiddleWithLeadingGap');
  }

  Future<void> test_column_multipleConditionalSpreads() async {
    await _expectLint(_columnFixture, 'multipleConditionalSpreads');
  }

  Future<void> test_column_conditionalMultiChildSpread() async {
    await _expectLint(_columnFixture, 'conditionalMultiChildSpread');
  }

  Future<void> test_column_conditionalMultiChildSpreadWithoutTrailingGap() async {
    await _expectNoLint(_columnFixture, 'conditionalMultiChildSpreadWithoutTrailingGap');
  }

  Future<void> test_column_ifElseBranches() async {
    await _expectLint(_columnFixture, 'ifElseBranches');
  }

  Future<void> test_column_ifElseBranchesWithMissingGap() async {
    await _expectNoLint(_columnFixture, 'ifElseBranchesWithMissingGap');
  }

  Future<void> test_column_conditionalGroupWithChildAndNoGap() async {
    await _expectNoLint(_columnFixture, 'conditionalGroupWithChildAndNoGap');
  }

  Future<void> _expectLint(File fixture, String name) async {
    final analysis = await _analyzeCase(fixture, name);
    final gap = analysis.firstGap;
    expect(gap, isNotNull, reason: 'Expected a SizedBox in ${fixture.path}/$name');

    assertDiagnosticsIn(analysis.diagnostics, [lint(gap!.offset, gap.end - gap.offset)]);
  }

  Future<void> _expectNoLint(File fixture, String name) async {
    final analysis = await _analyzeCase(fixture, name);
    assertDiagnosticsIn(analysis.diagnostics, const []);
  }

  Future<_CaseAnalysis> _analyzeCase(File fixture, String name) async {
    final source = fixture.readAsStringSync();
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final function = unit.declarations.whereType<FunctionDeclaration>().firstWhere(
      (function) => function.name.lexeme == name,
    );

    final collector = _SizedBoxCollector();
    function.accept(collector);

    newFile(testFilePath, source);
    result = await resolveFile(testFilePath);

    final diagnostics = result.diagnostics
        .where(
          (diagnostic) =>
              diagnostic.diagnosticCode == PreferFlexSpacingRule.code &&
              diagnostic.offset >= function.offset &&
              diagnostic.offset < function.end,
        )
        .toList();

    return _CaseAnalysis(diagnostics: diagnostics, firstGap: collector.nodes.isEmpty ? null : collector.nodes.first);
  }
}

class _CaseAnalysis {
  const _CaseAnalysis({required this.diagnostics, required this.firstGap});

  final List<Diagnostic> diagnostics;
  final AstNode? firstGap;
}

class _SizedBoxCollector extends RecursiveAstVisitor<void> {
  final nodes = <AstNode>[];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'SizedBox') nodes.add(node);
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.constructorName.type.name.lexeme == 'SizedBox') nodes.add(node);
    super.visitInstanceCreationExpression(node);
  }
}

final _rowFixture = File('test/fixtures/prefer_flex_spacing_row_cases.dart');
final _columnFixture = File('test/fixtures/prefer_flex_spacing_column_cases.dart');
