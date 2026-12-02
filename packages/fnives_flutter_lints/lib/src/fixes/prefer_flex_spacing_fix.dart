import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:analyzer_plugin/utilities/range_factory.dart';

import '../rules/prefer_flex_spacing.dart';

class PreferFlexSpacingFix extends ResolvedCorrectionProducer {
  static const _fixKind = FixKind(
    'fnives.fix.preferFlexSpacing',
    DartFixKindPriority.standard,
    'Use spacing instead of SizedBox',
  );

  PreferFlexSpacingFix({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _fixKind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final data = flexSpacingFixDataForDiagnostic(node);
    if (data == null) return;

    final children = _childrenArgument(data.arguments);
    if (children == null) return;

    final gaps = <(ListLiteral, AstNode)>[];
    for (final gap in data.gaps) {
      final parent = gap.parent;
      if (parent is! ListLiteral) return;
      gaps.add((parent, gap));
    }

    await builder.addDartFileEdit(file, (builder) {
      for (final (parent, gap) in gaps) {
        builder.addDeletion(range.nodeInList(parent.elements, gap as CollectionElement));
      }

      final offset = children.offset;
      final content = unitResult.content;
      final lineStart = content.lastIndexOf('\n', offset - 1) + 1;
      final indent = content.substring(lineStart, offset);
      final startsLine = indent.trim().isEmpty;

      if (startsLine) {
        builder.addInsertion(lineStart, (builder) {
          builder.write('${indent}spacing: ${data.size},\n');
        });
      } else {
        builder.addInsertion(offset, (builder) {
          builder.write('spacing: ${data.size}, ');
        });
      }
    });
  }
}

/// Returns the spacing candidate when [node] is one of its reported gaps.
SpacingCandidate? flexSpacingFixDataForDiagnostic(AstNode node) {
  for (AstNode? current = node; current != null; current = current.parent) {
    final candidate = spacingCandidateForFlex(current);
    if (candidate != null && candidate.gaps.any((gap) => identical(gap, node))) {
      return candidate;
    }
  }
  return null;
}

NamedArgument? _childrenArgument(ArgumentList arguments) {
  for (final argument in arguments.arguments) {
    if (argument is NamedArgument && argument.name.lexeme == 'children') {
      return argument;
    }
  }
  return null;
}
