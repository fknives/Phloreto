/// A rectangle in source-image pixel coordinates.
class ImageBox {
  const ImageBox({required this.x1, required this.y1, required this.x2, required this.y2})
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
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageBox && other.x1 == x1 && other.y1 == y1 && other.x2 == x2 && other.y2 == y2;

  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);

  @override
  String toString() => 'ImageBox($x1, $y1, $x2, $y2)';
}
