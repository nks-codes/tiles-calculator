import 'dart:math' as math;

/// A point in millimetres. x grows to the right, y grows DOWN
/// (same as screen coordinates). The room's top-left corner is (0, 0).
class MmPoint {
  const MmPoint(this.x, this.y);
  final double x;
  final double y;
}

/// Axis-aligned rectangle in millimetres.
class Box {
  const Box(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
  double get area => width * height;

  /// The overlapping part of two rectangles, or null when they do not overlap.
  Box? intersect(Box other) {
    final l = math.max(left, other.left);
    final t = math.max(top, other.top);
    final r = math.min(right, other.right);
    final b = math.min(bottom, other.bottom);
    if (r <= l || b <= t) return null;
    return Box(l, t, r, b);
  }

  bool containsPoint(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;
}
