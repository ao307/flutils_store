import 'dart:math' as math;
import 'dart:ui';

/// Where the thread goes through the cloth, once around a box.
class Seam {
  /// Lays the holes for a box of [size]. It starts at the middle of the bottom
  /// edge, where the bow hangs free, and runs the way the text does.
  factory Seam({
    required Size size,
    required double radius,
    required double inset,
    required double stitch,
    required double gap,
    required bool rtl,
  }) {
    // On a box too small for the inset, the seam stays inside it.
    final edge = math.min(inset, size.shortestSide / 2 - 1);
    final box = (Offset.zero & size).deflate(math.max(0, edge));
    final round = Radius.circular(
      math.max(0, math.min(radius - edge, box.shortestSide / 2)),
    );
    final middle = box.center.dx;
    final path = Path()
      ..moveTo(middle, box.bottom)
      ..lineTo(box.right - round.x, box.bottom)
      ..arcToPoint(
        Offset(box.right, box.bottom - round.y),
        radius: round,
        clockwise: false,
      )
      ..lineTo(box.right, box.top + round.y)
      ..arcToPoint(
        Offset(box.right - round.x, box.top),
        radius: round,
        clockwise: false,
      )
      ..lineTo(box.left + round.x, box.top)
      ..arcToPoint(
        Offset(box.left, box.top + round.y),
        radius: round,
        clockwise: false,
      )
      ..lineTo(box.left, box.bottom - round.y)
      ..arcToPoint(
        Offset(box.left + round.x, box.bottom),
        radius: round,
        clockwise: false,
      )
      ..lineTo(middle, box.bottom);
    final metric = path.computeMetrics().first;
    final count = math.max(3, (metric.length / (stitch + gap)).round());
    return Seam._(
      metric,
      count,
      metric.length / count,
      stitch / (stitch + gap),
      rtl ? size.width : null,
    );
  }

  const Seam._(this._metric, this.count, this.step, this.share, this._mirror);

  final PathMetric _metric;

  /// How many stitches go round.
  final int count;

  /// From the start of a stitch to the start of the next.
  final double step;

  /// The part of a [step] that the thread shows for.
  final double share;

  /// The width to mirror in, when it runs the other way.
  final double? _mirror;

  /// The place [distance] along the seam and the way it goes there.
  ({Offset at, Offset way}) follow(double distance) {
    final length = _metric.length;
    final tangent = _metric.getTangentForOffset(distance.clamp(0, length))!;
    final mirror = _mirror;
    return mirror == null
        ? (at: tangent.position, way: tangent.vector)
        : (
            at: Offset(mirror - tangent.position.dx, tangent.position.dy),
            way: Offset(-tangent.vector.dx, tangent.vector.dy),
          );
  }

  /// The two holes of one stitch.
  (Offset, Offset) holes(int stitch) =>
      (follow(stitch * step).at, follow((stitch + share) * step).at);
}
