// Column cases for the prefer_flex_spacing rule.
//
// Each function is one test case; the `expect` comments document the result.

class Column {
  Column({this.spacing = 0, this.children = const []});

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
  Column(children: [0, SizedBox(height: 8.0), 1]);
}

// expect: none
void flatNoGap() {
  Column(children: [0, 1]);
}

// expect: none
void flatDifferentGaps() {
  Column(children: [0, SizedBox(height: 8.0), 1, SizedBox(height: 12.0), 2]);
}

// expect: prefer_flex_spacing
void conditionalSpreadWithTrailingGap() {
  Column(
    children: [
      if (true) ...[0, SizedBox(height: 8.0)],
      1,
    ],
  );
}

// expect: none
void conditionalSpreadWithoutFollowingChild() {
  Column(
    children: [
      if (true) ...[0, SizedBox(height: 8.0)],
    ],
  );
}

// expect: none
void conditionalGapOnly() {
  Column(children: [0, if (true) SizedBox(height: 8.0), 1]);
}

// expect: none
void leadingGap() {
  Column(children: [SizedBox(height: 8.0), 0]);
}

// expect: none
void trailingGap() {
  Column(children: [0, SizedBox(height: 8.0)]);
}

// expect: none
void existingSpacing() {
  Column(spacing: 8.0, children: [0, SizedBox(height: 8.0), 1]);
}

// expect: none
void crossAxisWidth() {
  Column(children: [0, SizedBox(width: 8.0), 1]);
}

// expect: none
void crossAxisSize() {
  Column(children: [0, SizedBox(height: 8.0, width: 8.0), 1]);
}

// expect: none
void infiniteSize() {
  Column(
    children: [
      0,
      SizedBox(height: double.infinity),
      1,
    ],
  );
}

// expect: none
void sizedBoxWithChild() {
  Column(children: [0, SizedBox(height: 8.0, child: null), 1]);
}

// expect: prefer_flex_spacing (one diagnostic at the first gap)
void multipleUniformGaps() {
  Column(children: [0, SizedBox(height: 8.0), 1, SizedBox(height: 8.0), 2]);
}

// expect: prefer_flex_spacing
void conditionalGapBeforeConditionalChild() {
  Column(
    children: [
      0,
      if (true) ...[SizedBox(height: 8.0), 1],
    ],
  );
}

// expect: none (missing gap before the conditional group)
void conditionalSpreadInMiddleWithoutLeadingGap() {
  Column(
    children: [
      0,
      if (true) ...[1, SizedBox(height: 8.0)],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void conditionalSpreadInMiddleWithLeadingGap() {
  Column(
    children: [
      0,
      SizedBox(height: 8.0),
      if (true) ...[1, SizedBox(height: 8.0)],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void multipleConditionalSpreads() {
  Column(
    children: [
      if (true) ...[0, SizedBox(height: 8.0)],
      if (true) ...[1, SizedBox(height: 8.0)],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void conditionalMultiChildSpread() {
  Column(
    children: [
      if (true) ...[0, SizedBox(height: 8.0), 1, SizedBox(height: 8.0)],
      2,
    ],
  );
}

// expect: none (missing gap before the next child)
void conditionalMultiChildSpreadWithoutTrailingGap() {
  Column(
    children: [
      if (true) ...[0, SizedBox(height: 8.0), 1],
      2,
    ],
  );
}

// expect: prefer_flex_spacing
void ifElseBranches() {
  Column(
    children: [
      if (true) ...[
        0,
        SizedBox(height: 8.0),
      ] else if (false) ...[
        1,
        SizedBox(height: 8.0),
      ],
      2,
    ],
  );
}

// expect: none (one branch is missing its gap)
void ifElseBranchesWithMissingGap() {
  Column(
    children: [
      if (true) ...[0, SizedBox(height: 8.0)] else if (false) ...[1],
      2,
    ],
  );
}

// expect: none
void conditionalGroupWithChildAndNoGap() {
  Column(
    children: [
      if (true) ...[0],
      1,
    ],
  );
}
