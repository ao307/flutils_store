import 'package:flutter/widgets.dart';

/// How a `StitchedFrame` looks and moves.
///
/// Every colour left out follows the app's theme, in light and dark.
@immutable
class StitchedFrameStyle {
  /// Creates a style; every value has a default.
  const StitchedFrameStyle({
    this.color,
    this.threadColor,
    this.needleColor = const Color(0xFFC9D1DB),
    this.shadow = const [],
    this.radius = 28,
    this.inset = 14,
    this.padding,
    this.stitch = 15,
    this.gap = 8,
    this.threadWidth = 4,
    this.slant = 0.14,
    this.needleLength = 58,
    this.weave = true,
    this.bow = true,
    this.roundDuration = const Duration(milliseconds: 5200),
    this.unravelDuration = const Duration(milliseconds: 1300),
    this.bowDuration = const Duration(milliseconds: 900),
  }) : assert(radius >= 0, 'radius cannot be negative'),
       assert(inset >= 0, 'inset cannot be negative'),
       assert(stitch > 0, 'stitch must be more than 0'),
       assert(gap > 0, 'gap must be more than 0: stitches need holes between'),
       assert(threadWidth > 0, 'threadWidth must be more than 0'),
       assert(needleLength > 0, 'needleLength must be more than 0');

  /// The cloth. The theme's `surfaceContainerHigh` by default.
  final Color? color;

  /// The thread. The theme's primary colour by default.
  final Color? threadColor;

  /// The needle.
  final Color needleColor;

  /// Shadows under the cloth. None by default.
  final List<BoxShadow> shadow;

  /// The corners of the cloth; the seam follows them.
  final double radius;

  /// How far in from the edge the seam runs.
  final double inset;

  /// The space around what is on the cloth. By default 22 more than [inset], so
  /// that nothing lies under the seam.
  final EdgeInsetsGeometry? padding;

  /// The length of a stitch. It is stretched a little so that a whole number of
  /// them goes round.
  final double stitch;

  /// The space between two stitches, where the thread is under the cloth.
  final double gap;

  /// The thickness of the thread.
  final double threadWidth;

  /// How far each stitch leans off the seam, in radians: 0 looks like a machine
  /// made it.
  final double slant;

  /// The length of the needle.
  final double needleLength;

  /// Whether the cloth shows its threads.
  final bool weave;

  /// Whether the thread is tied in a bow once the seam is closed.
  final bool bow;

  /// How long the needle takes for the whole way round; a part of the way takes
  /// that part of the time.
  final Duration roundDuration;

  /// How long the thread takes to come out of the whole seam.
  final Duration unravelDuration;

  /// How long the bow takes to be tied.
  final Duration bowDuration;

  /// The same style with some values changed.
  StitchedFrameStyle copyWith({
    Color? color,
    Color? threadColor,
    Color? needleColor,
    List<BoxShadow>? shadow,
    double? radius,
    double? inset,
    EdgeInsetsGeometry? padding,
    double? stitch,
    double? gap,
    double? threadWidth,
    double? slant,
    double? needleLength,
    bool? weave,
    bool? bow,
    Duration? roundDuration,
    Duration? unravelDuration,
    Duration? bowDuration,
  }) => StitchedFrameStyle(
    color: color ?? this.color,
    threadColor: threadColor ?? this.threadColor,
    needleColor: needleColor ?? this.needleColor,
    shadow: shadow ?? this.shadow,
    radius: radius ?? this.radius,
    inset: inset ?? this.inset,
    padding: padding ?? this.padding,
    stitch: stitch ?? this.stitch,
    gap: gap ?? this.gap,
    threadWidth: threadWidth ?? this.threadWidth,
    slant: slant ?? this.slant,
    needleLength: needleLength ?? this.needleLength,
    weave: weave ?? this.weave,
    bow: bow ?? this.bow,
    roundDuration: roundDuration ?? this.roundDuration,
    unravelDuration: unravelDuration ?? this.unravelDuration,
    bowDuration: bowDuration ?? this.bowDuration,
  );
}
