import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// How a `DominoList` falls and stands up.
@immutable
class DominoListStyle {
  /// Creates a style; every value has a default.
  const DominoListStyle({
    this.spacing = 12,
    this.reach = 10,
    this.angle = 1.34,
    this.depth = 0.0013,
    this.shade = const Color(0x73000000),
    this.stagger = const Duration(milliseconds: 75),
    this.fallDuration = const Duration(milliseconds: 380),
    this.restDuration = const Duration(milliseconds: 90),
    this.riseDuration = const Duration(milliseconds: 520),
  }) : assert(spacing >= 0, 'spacing cannot be negative'),
       assert(reach >= 0, 'reach cannot be negative'),
       assert(
         angle > 0 && angle < math.pi / 2,
         'angle is in radians, between standing (0) and flat (pi / 2)',
       ),
       assert(depth >= 0, 'depth cannot be negative');

  /// The space after each tile.
  final double spacing;

  /// How many tiles the falling one takes down with it. The ones after them
  /// slide up without falling, so a long list does not keep anyone waiting.
  final int reach;

  /// How far over a tile goes, in radians: a little less than a quarter turn.
  final double angle;

  /// How strong the perspective is; 0 is flat.
  final double depth;

  /// What darkens a tile as it turns away from the light.
  final Color shade;

  /// The time from one tile being hit to the next.
  final Duration stagger;

  /// How long one tile takes to fall.
  final Duration fallDuration;

  /// How long they all lie still before the first stands up.
  final Duration restDuration;

  /// How long one tile takes to stand up.
  final Duration riseDuration;

  /// The same style with some values changed.
  DominoListStyle copyWith({
    double? spacing,
    int? reach,
    double? angle,
    double? depth,
    Color? shade,
    Duration? stagger,
    Duration? fallDuration,
    Duration? restDuration,
    Duration? riseDuration,
  }) => DominoListStyle(
    spacing: spacing ?? this.spacing,
    reach: reach ?? this.reach,
    angle: angle ?? this.angle,
    depth: depth ?? this.depth,
    shade: shade ?? this.shade,
    stagger: stagger ?? this.stagger,
    fallDuration: fallDuration ?? this.fallDuration,
    restDuration: restDuration ?? this.restDuration,
    riseDuration: riseDuration ?? this.riseDuration,
  );
}
