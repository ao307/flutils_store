import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'domino_list_style.dart';

/// One tile of the list, and how it stood when the present fall began.
class Tile<T> {
  /// Creates a tile.
  const Tile({
    required this.id,
    required this.item,
    required this.index,
    this.leaving = false,
    this.order,
    this.lean = 0,
    this.open = 1,
  });

  /// What tells it from the others.
  final Object id;

  /// What it shows.
  final T item;

  /// Its place in the list; for one that is leaving, the last it had.
  final int index;

  /// Whether it was taken out and is on its way.
  final bool leaving;

  /// Its turn to be hit, from 0. Null when nothing hits it.
  final int? order;

  /// How far over it was: 0 standing, 1 lying.
  final double lean;

  /// How much of its place it took up, 0 to 1.
  final double open;
}

/// Where every tile is at each moment of one fall.
///
/// It is worked out from the time alone and starts from where each tile was, so
/// a new fall can begin in the middle of another with no jump.
class Tumble {
  /// Plans a fall in which the tiles up to turn [last] are hit.
  Tumble(DominoListStyle style, {required int last})
    : _stagger = _ms(style.stagger),
      _fall = math.max(1, _ms(style.fallDuration)),
      _rise = math.max(1, _ms(style.riseDuration)),
      _up =
          last * _ms(style.stagger) +
          math.max(1, _ms(style.fallDuration)) +
          _ms(style.restDuration),
      _last = last;

  final double _stagger;
  final double _fall;
  final double _rise;
  final double _up;
  final int _last;

  static double _ms(Duration time) => time.inMicroseconds / 1000;

  /// How long all of it takes.
  Duration get duration => Duration(
    microseconds: ((_up + _last * _stagger * 0.5 + _rise) * 1000).round(),
  );

  /// How far over [tile] is [at] milliseconds in: 0 standing, 1 lying, a little
  /// below 0 as it rocks back.
  double lean(Tile<Object?> tile, double at) {
    final order = tile.order;
    if (order == null) {
      return tile.leaving
          ? tile.lean + (1 - tile.lean) * _drop.transform(_part(at, 0, _fall))
          : _settling(tile, at);
    }
    final hit = order * _stagger;
    if (at < hit) return _settling(tile, at);
    final up = _up + order * _stagger * 0.5;
    if (at < up || tile.leaving) {
      final from = _settling(tile, hit);
      return from + (1 - from) * _drop.transform(_part(at, hit, _fall));
    }
    return 1 - Curves.easeOutBack.transform(_part(at, up, _rise));
  }

  /// How much of its place [tile] takes up [at] milliseconds in.
  double open(Tile<Object?> tile, double at) {
    if (!tile.leaving) {
      return tile.open +
          (1 - tile.open) * Curves.easeOut.transform(_part(at, 0, _rise * 0.6));
    }
    // Its place closes once it is down, while the others lie.
    final from = tile.order == null ? 0.0 : tile.order! * _stagger + _fall;
    return tile.open *
        (1 - Curves.easeInOut.transform(_part(at, from, _rise * 0.8)));
  }

  /// A tile that nothing has hit yet goes on standing up.
  double _settling(Tile<Object?> tile, double at) => tile.lean == 0
      ? 0
      : tile.lean * (1 - Curves.easeOutBack.transform(_part(at, 0, _rise)));

  static double _part(double at, double from, double time) =>
      ((at - from) / time).clamp(0.0, 1.0);

  static const _drop = _Drop();
}

/// Slow to tip, fast to land, and a small bounce.
class _Drop extends Curve {
  const _Drop();

  static const _lands = 0.78;

  @override
  double transformInternal(double t) => t < _lands
      ? math.pow(t / _lands, 2.4).toDouble()
      : 1 - 0.07 * math.sin((t - _lands) / (1 - _lands) * math.pi);
}
