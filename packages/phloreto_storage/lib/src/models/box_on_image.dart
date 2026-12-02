/// A rectangle in source-image pixel coordinates.
///
/// `x1,y1` is the top-left corner and `x2,y2` is the bottom-right corner.
class BoxOnImage {
  const BoxOnImage({required this.x1, required this.y1, required this.x2, required this.y2})
    : assert(x2 > x1, 'x2 must be greater than x1'),
      assert(y2 > y1, 'y2 must be greater than y1');

  final double x1;
  final double y1;
  final double x2;
  final double y2;

  double get width => x2 - x1;

  double get height => y2 - y1;

  double get area => width * height;

  @override
  String toString() => 'BoxOnImage($x1, $y1, $x2, $y2)';
}
