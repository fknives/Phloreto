import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// Prefers `Row.spacing` and `Column.spacing` over empty `SizedBox` separators.
///
/// The rule handles flat child lists with uniform gaps,
/// plus conditional spreads that form a non-empty flat sequence of children and gaps.
class PreferFlexSpacingRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_flex_spacing',
    'Use flex spacing instead of a SizedBox separator.',
    correctionMessage: 'Remove the SizedBox and set spacing: {0}.',
  );

  PreferFlexSpacingRule()
    : super(
        name: 'prefer_flex_spacing',
        description: 'Use Row.spacing or Column.spacing for uniform gaps between children.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final visitor = _Visitor(this);
    registry.addInstanceCreationExpression(this, visitor);
    registry.addMethodInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final PreferFlexSpacingRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      _visitFlex(node);

  @override
  void visitMethodInvocation(MethodInvocation node) => _visitFlex(node);

  void _visitFlex(AstNode node) {
    final candidate = spacingCandidateForFlex(node);
    if (candidate == null) return;
    final gap = candidate.gaps.first;
    rule.reportAtNode(gap, arguments: [candidate.size]);
  }
}

class _Call {
  const _Call({
    required this.name,
    required this.selector,
    required this.arguments,
  });

  final String name;
  final String? selector;
  final ArgumentList arguments;
}

_Call? _callFor(AstNode node) {
  if (node is InstanceCreationExpression) {
    return _Call(
      name: node.constructorName.type.name.lexeme,
      selector: node.constructorName.name?.name,
      arguments: node.argumentList,
    );
  }
  if (node is MethodInvocation) {
    if (node.target != null) return null;
    return _Call(
      name: node.methodName.name,
      selector: null,
      arguments: node.argumentList,
    );
  }
  return null;
}

ListLiteral? _childrenArg(ArgumentList arguments) {
  for (final argument in arguments.arguments) {
    if (argument is! NamedArgument) continue;
    if (argument.name.lexeme != 'children') continue;
    final expression = argument.argumentExpression;
    if (expression is ListLiteral) return expression;
  }
  return null;
}

bool _hasSpacingArg(ArgumentList arguments) {
  for (final argument in arguments.arguments) {
    if (argument is! NamedArgument) continue;
    if (argument.name.lexeme == 'spacing') return true;
  }
  return false;
}

sealed class _FlexItem {
  const _FlexItem(this.node);

  final AstNode node;
}

final class _Child extends _FlexItem {
  const _Child(super.node);
}

final class _Gap extends _FlexItem {
  const _Gap(super.node, this.size);

  final String size;
}

class _IfGroup {
  const _IfGroup(this.entries);

  final List<_FlexItem> entries;
}

class _Validation {
  const _Validation(this.firstGap);

  final _Gap? firstGap;

  String? get size => firstGap?.size;
}

class _SpacingCandidate {
  const _SpacingCandidate({required this.gaps, required this.size});

  final List<_Gap> gaps;
  final String size;
}

enum _WidgetType { row, column }

_WidgetType? _widgetTypeFor(AstNode node) {
  final call = _callFor(node);
  if (call == null || call.selector != null) return null;
  return switch (call.name) {
    'Row' => _WidgetType.row,
    'Column' => _WidgetType.column,
    _ => null,
  };
}

/// Returns every gap that can be replaced by flex spacing and their shared size, or `null`
/// when the layout is outside the supported subset.
_SpacingCandidate? _spacingCandidateFor(
  ListLiteral children,
  _WidgetType widgetType,
) {
  final slots = _slotsFor(children, widgetType);
  if (slots == null) return null;

  final base = _validateItems(_layout(slots));
  if (base == null) return null;

  final groups = slots.whereType<_GroupSlot>();
  if (groups.isEmpty) {
    if (base.size == null) return null;
    return _spacingCandidateFromSlots(slots, base.size!);
  }

  String? gapSize = base.size;

  // Check each conditional on its own, with every other conditional absent.
  for (final group in groups) {
    final validation = _validateItems(_layout(slots, only: group));
    if (validation == null || validation.size == null) return null;

    if (gapSize == null) {
      gapSize = validation.size;
    } else if (gapSize != validation.size) {
      return null;
    }
  }

  return gapSize == null ? null : _spacingCandidateFromSlots(slots, gapSize);
}

_SpacingCandidate? _spacingCandidateFromSlots(List<_Slot> slots, String size) {
  final gaps = <_Gap>[
    for (final slot in slots)
      if (slot is _ItemSlot && slot.item is _Gap) slot.item as _Gap,
    for (final slot in slots)
      if (slot is _GroupSlot)
        for (final item in slot.group.entries)
          if (item is _Gap) item,
  ];
  if (gaps.isEmpty) return null;
  return _SpacingCandidate(gaps: gaps, size: size);
}

/// A validated replacement candidate for one flex widget.
///
/// [gaps] contains every `SizedBox` that should be removed, and [size] is the source text of the shared spacing value.
class SpacingCandidate {
  const SpacingCandidate({
    required this.arguments,
    required this.gaps,
    required this.size,
  });

  final ArgumentList arguments;
  final List<AstNode> gaps;
  final String size;
}

/// Returns a spacing candidate for [flex], or `null`
/// when [flex] is not a supported Row/Column layout or has no equivalent spacing replacement.
SpacingCandidate? spacingCandidateForFlex(AstNode flex) {
  final widgetType = _widgetTypeFor(flex);
  if (widgetType == null) return null;

  final call = _callFor(flex);
  if (call == null || _hasSpacingArg(call.arguments)) return null;
  final children = _childrenArg(call.arguments);
  if (children == null) return null;

  final candidate = _spacingCandidateFor(children, widgetType);
  if (candidate == null) return null;

  return SpacingCandidate(
    arguments: call.arguments,
    gaps: [for (final gap in candidate.gaps) gap.node],
    size: candidate.size,
  );
}

sealed class _Slot {
  const _Slot();
}

final class _ItemSlot extends _Slot {
  const _ItemSlot(this.item);

  final _FlexItem item;
}

final class _GroupSlot extends _Slot {
  const _GroupSlot(this.group);

  final _IfGroup group;
}

/// Flattens the top-level child list into ordered slots.
///
/// Each normal child or `SizedBox` becomes an [_ItemSlot].
/// A supported conditional spread becomes a [_GroupSlot].
/// Returns `null` for collection structures outside the supported subset,
/// so the caller can leave the layout alone.
List<_Slot>? _slotsFor(ListLiteral children, _WidgetType widgetType) {
  final slots = <_Slot>[];

  for (final element in children.elements) {
    if (element is Expression) {
      slots.add(_ItemSlot(_itemFor(element, widgetType)));
    } else if (element is IfElement) {
      final groups = _groupsForIf(element, widgetType);
      if (groups == null) return null;
      slots.addAll(groups);
    } else {
      // For-elements, unconditional spreads and other collection structures
      // are outside the supported subset.
      return null;
    }
  }

  return slots;
}

List<_FlexItem> _layout(List<_Slot> slots, {_GroupSlot? only}) {
  final layout = <_FlexItem>[];

  for (final slot in slots) {
    if (slot is _ItemSlot) {
      layout.add(slot.item);
    } else if (slot is _GroupSlot && identical(slot, only)) {
      layout.addAll(slot.group.entries);
    }
  }

  return layout;
}

List<_GroupSlot>? _groupsForIf(IfElement element, _WidgetType widgetType) {
  final groups = <_GroupSlot>[];
  var current = element;

  while (true) {
    final entries = _entriesForBranch(current.thenElement, widgetType);
    if (entries == null) return null;
    if (entries.isNotEmpty) {
      groups.add(_GroupSlot(_IfGroup(entries)));
    }

    final elseElement = current.elseElement;
    if (elseElement == null) break;
    if (elseElement is IfElement) {
      current = elseElement;
      continue;
    }

    final elseEntries = _entriesForBranch(elseElement, widgetType);
    if (elseEntries == null) return null;
    if (elseEntries.isNotEmpty) {
      groups.add(_GroupSlot(_IfGroup(elseEntries)));
    }
    break;
  }

  return groups;
}

List<_FlexItem>? _entriesForBranch(
  CollectionElement branch,
  _WidgetType widgetType,
) {
  if (branch is Expression) {
    return [_itemFor(branch, widgetType)];
  }
  if (branch is! SpreadElement) return null;

  final expression = branch.expression;
  if (expression is! ListLiteral) return null;

  final entries = <_FlexItem>[];
  for (final child in expression.elements) {
    if (child is! Expression) return null;
    entries.add(_itemFor(child, widgetType));
  }
  return entries;
}

_FlexItem _itemFor(AstNode node, _WidgetType widgetType) {
  final size = _gapSize(node, widgetType);
  return size == null ? _Child(node) : _Gap(node, size);
}

_Validation? _validateItems(List<_FlexItem> items) {
  if (items.isEmpty) return const _Validation(null);
  if (items.first is _Gap || items.last is _Gap) return null;

  final childIndices = [
    for (var index = 0; index < items.length; index++)
      if (items[index] is _Child) index,
  ];
  if (childIndices.length < 2) {
    if (items.any((item) => item is _Gap)) return null;
    return const _Validation(null);
  }

  _Gap? firstGap;
  for (var index = 0; index < childIndices.length - 1; index++) {
    final between = items.sublist(
      childIndices[index] + 1,
      childIndices[index + 1],
    );
    if (between.length != 1) return null;
    final gap = between.single;
    if (gap is! _Gap) return null;

    if (firstGap == null) {
      firstGap = gap;
    } else if (firstGap.size != gap.size) {
      return null;
    }
  }
  return _Validation(firstGap);
}

String? _gapSize(AstNode node, _WidgetType widgetType) {
  final call = _callFor(node);
  if (call == null || call.selector != null || call.name != 'SizedBox') {
    return null;
  }

  Expression? sizeExpression;
  var hasChild = false;
  var hasKey = false;

  for (final argument in call.arguments.arguments) {
    if (argument is! NamedArgument) return null;

    switch (argument.name.lexeme) {
      case 'child':
        hasChild = true;
      case 'key':
        hasKey = true;
      case 'width':
        if (widgetType == _WidgetType.column) return null;
        sizeExpression = argument.argumentExpression;
      case 'height':
        if (widgetType == _WidgetType.row) return null;
        sizeExpression = argument.argumentExpression;
      default:
        return null;
    }
  }

  if (hasChild || hasKey || sizeExpression == null) return null;
  final source = sizeExpression.toSource();
  if (!_isPositiveSize(sizeExpression, source)) return null;
  return source;
}

bool _isPositiveSize(Expression expression, String source) {
  if (expression is IntegerLiteral) {
    final value = expression.value;
    return value != null && value > 0;
  }
  if (expression is DoubleLiteral) {
    return expression.value.isFinite && expression.value > 0;
  }
  if (expression is SimpleIdentifier ||
      expression is PrefixedIdentifier ||
      expression is PropertyAccess) {
    return !source.contains('infinity') && !source.contains('nan');
  }
  return false;
}
