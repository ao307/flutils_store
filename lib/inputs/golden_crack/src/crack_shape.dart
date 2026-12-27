import 'dart:math' as math;
import 'dart:ui';

/// One piece of the broken surface.
class Shard {
  /// Creates a piece from its outline, its middle and the way it moves.
  const Shard(this.path, this.middle, this.away, this.turn);

  /// Its outline, where it was before it broke.
  final Path path;

  /// What it turns around.
  final Offset middle;

  /// The way it moves off, one unit long.
  final Offset away;

  /// Which way it turns, and how much: -1 to 1.
  final double turn;
}

/// The cracks and the pieces of one surface. The same [seed] on the same size
/// always breaks the same way.
class CrackShape {
  /// Breaks a surface of [size] at [hit].
  factory CrackShape({
    required Size size,
    required double radius,
    required Offset hit,
    required int cracks,
    required int seed,
  }) {
    final random = math.Random(seed);
    // The ends are spread along the edge, not by angle: on a wide field even
    // angles would send nearly all of them to the long sides near the hit.
    final around = 2 * (size.width + size.height);
    final slot = around / cracks;
    final start = random.nextDouble() * slot;
    final angles = [
      for (var i = 0; i < cracks; i++)
        (_onEdge(size, start + slot * (i + (random.nextDouble() - 0.5) * 0.5)) -
                hit)
            .direction,
    ]..sort();

    final reach = size.width + size.height;
    final surface = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final rays = [
      for (var i = 0; i < cracks; i++)
        _ray(
          hit: hit,
          angle: angles[i],
          // A crack that keeps to its own side of the gap to its neighbours
          // can never cross one.
          room: math.min(
            _turn(angles[(i - 1) % cracks], angles[i]),
            _turn(angles[i], angles[(i + 1) % cracks]),
          ),
          length: _toEdge(size, hit, angles[i]),
          random: random,
        ),
    ];

    final shards = <Shard>[];
    for (var i = 0; i < cracks; i++) {
      final from = angles[i];
      final wide = _turn(from, angles[(i + 1) % cracks]);
      final outline = Path()
        ..addPolygon([
          ...rays[i],
          // Out past the edge and around, then cut to the surface below.
          for (var k = 0; k <= 8; k++)
            hit + Offset.fromDirection(from + wide * k / 8, reach),
          ...rays[(i + 1) % cracks].reversed.take(rays.first.length - 1),
        ], true);
      final path = Path.combine(PathOperation.intersect, outline, surface);
      final box = path.getBounds();
      final away = box.center - hit;
      shards.add(
        Shard(
          path,
          box.center,
          away.distance < 0.01 ? Offset.zero : away / away.distance,
          random.nextDouble() * 2 - 1,
        ),
      );
    }

    // Short cracks that go nowhere: they break the look of a star.
    final twigs = <List<Offset>>[];
    for (final ray in rays) {
      final long = (ray.last - ray.first).distance;
      if (long < size.shortestSide * 0.7) continue;
      final from = ray[2 + random.nextInt(2)];
      final angle =
          (ray.last - ray.first).direction +
          (random.nextBool() ? 1 : -1) * (0.5 + random.nextDouble() * 0.5);
      final step = math.min(long * 0.13, 16.0);
      twigs.add([
        from,
        from + Offset.fromDirection(angle, step),
        from +
            Offset.fromDirection(angle, step) +
            Offset.fromDirection(angle * 1.12, step * 0.7),
      ]);
    }
    return CrackShape._(surface, shards, rays, twigs, hit);
  }

  const CrackShape._(
    this.surface,
    this.shards,
    this.rays,
    this.twigs,
    this.hit,
  );

  /// The whole surface.
  final Path surface;

  /// Its pieces, side by side.
  final List<Shard> shards;

  /// The cracks between the pieces, each from the hit to the edge.
  final List<List<Offset>> rays;

  /// The short cracks inside the pieces.
  final List<List<Offset>> twigs;

  /// Where it was hit.
  final Offset hit;

  static const _joints = 6;

  static List<Offset> _ray({
    required Offset hit,
    required double angle,
    required double room,
    required double length,
    required math.Random random,
  }) {
    final sway = math.min(room * 0.34, 0.2);
    return [
      hit,
      for (var j = 1; j <= _joints; j++)
        hit +
            Offset.fromDirection(
              j == _joints
                  ? angle
                  : angle + (random.nextDouble() * 2 - 1) * sway,
              length * j / _joints,
            ),
    ];
  }

  /// The way round from [a] to [b], always forwards.
  static double _turn(double a, double b) {
    final turn = (b - a) % (2 * math.pi);
    return turn == 0 ? 2 * math.pi : turn;
  }

  static Offset _onEdge(Size size, double at) {
    var left = at % (2 * (size.width + size.height));
    if (left < size.width) return Offset(left, 0);
    left -= size.width;
    if (left < size.height) return Offset(size.width, left);
    left -= size.height;
    if (left < size.width) return Offset(size.width - left, size.height);
    return Offset(0, size.height - (left - size.width));
  }

  static double _toEdge(Size size, Offset from, double angle) {
    final x = math.cos(angle);
    final y = math.sin(angle);
    final across = x == 0
        ? double.infinity
        : ((x > 0 ? size.width : 0) - from.dx) / x;
    final down = y == 0
        ? double.infinity
        : ((y > 0 ? size.height : 0) - from.dy) / y;
    return math.min(across, down);
  }
}
