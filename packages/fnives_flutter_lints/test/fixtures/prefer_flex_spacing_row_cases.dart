// Row cases for the prefer_flex_spacing rule.
//
// Each function is one test case; the `expect` comments document the result.

class Row {
  Row({this.spacing = 0, this.children = const []});

  final double spacing;
  final List<Object> children;
}

class SizedBox {
  const SizedBox({this.width, this.height, this.child});

  final double? width;
  final double? height;
  final Object? child;
}

// expect: prefer_flex_spacing
void flatUniformGap() {
  Row(children: [0, SizedBox(width: 8.0), 1]);
}

// expect: none
void flatNoGap() {
  Row(children: [0, 1]);
}

// expect: none
void flatDifferentGaps() {
  Row(children: [0, SizedBox(width: 8.0), 1, SizedBox(width: 12.0), 2]);
}

// expect: prefer_flex_spacing
void conditionalSpreadWithTrailingGap() {
  Row(
    children: [
      if (true) ...[0, SizedBox(width: 8.0)],
      1,
    ],
  );
}

// expect: none
void conditionalSpreadWithoutFollowingChild() {
  Row(
    children: [
      if (true) ...[0, SizedBox(width: 8.0)],
    ],
  );
}

// expect: none
void conditionalGapOnly() {
  Row(children: [0, if (true) SizedBox(width: 8.0), 1]);
}

// expect: none
void leadingGap() {
  Row(children: [SizedBox(width: 8.0), 0]);
}

// expect: none
void trailingGap() {
  Row(children: [0, SizedBox(width: 8.0)]);
}

// expect: none
void existingSpacing() {
  Row(spacing: 8.0, children: [0, SizedBox(width: 8.0), 1]);
}

// expect: none
void crossAxisHeight() {
  Row(children: [0, SizedBox(height: 8.0), 1]);
}

// expect: none
void crossAxisSize() {
  Row(children: [0, SizedBox(width: 8.0, height: 8.0), 1]);
}

// expect: none
void infiniteSize() {
  Row(
    children: [
      0,
      SizedBox(width: double.infinity),
      1,
    ],
  );
}

// expect: none
void sizedBoxWithChild() {
  Row(children: [0, SizedBox(width: 8.0, child: null), 1]);
}

// expect: prefer_flex_spacing (one diagnostic at the first gap)
void multipleUniformGaps() {
  Row(children: [0, SizedBox(width: 8.0), 1, SizedBox(width: 8.0), 2]);
}

// expect: prefer_flex_spacing
void conditionalGapBeforeConditionalChild() {
  Row(
    children: [
      0,
      if (true) ...[SizedBox(width: 8.0), 1],
    ],
  );
}

// expect: none (missing gap before the conditional group)
void conditionalSpreadInMiddleWithoutLeadingGap() {
  Row(
    children: [
      0,
      if (true) ...[1, SizedBox(width: 8.0)],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void conditionalSpreadInMiddleWithLeadingGap() {
  Row(
    children: [
      0,
      SizedBox(width: 8.0),
      if (true) ...[1, SizedBox(width: 8.0)],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void multipleConditionalSpreads() {
  Row(
    children: [
      if (true) ...[0, SizedBox(width: 8.0)],
      if (true) ...[1, SizedBox(width: 8.0)],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void conditionalMultiChildSpread() {
  Row(
    children: [
      if (true) ...[0, SizedBox(width: 8.0), 1, SizedBox(width: 8.0)],
      2,
    ],
  );
}

// expect: none (missing gap before the next child)
void conditionalMultiChildSpreadWithoutTrailingGap() {
  Row(
    children: [
      if (true) ...[0, SizedBox(width: 8.0), 1],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void ifElseBranches() {
  Row(
    children: [
      if (true) ...[
        0,
        SizedBox(width: 8.0),
      ] else if (false) ...[
        1,
        SizedBox(width: 8.0),
      ],
      2,
    ],
  );
}

// expect: none (one branch is missing its gap)
void ifElseBranchesWithMissingGap() {
  Row(
    children: [
      if (true) ...[0, SizedBox(width: 8.0)] else if (false) ...[1],
      2,
    ],
  );
}

// expect: none
void conditionalGroupWithChildAndNoGap() {
  Row(
    children: [
      if (true) ...[0],
      1,
    ],
  );
}
