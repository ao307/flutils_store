import 'package:flutter/widgets.dart';

/// How a `SlideToConfirm` looks and moves.
///
/// Every colour left out follows the app's theme, in light and dark.
@immutable
class SlideToConfirmStyle {
  /// Creates a style; every value has a default.
  const SlideToConfirmStyle({
    this.trackColor,
    this.foregroundColor,
    this.fillColor,
    this.thumbColor,
    this.thumbIconColor,
    this.successColor = const Color(0xFF0B7A57),
    this.onSuccessColor = const Color(0xFFFFFFFF),
    this.textStyle,
    this.thumbSize = 52,
    this.padding = 6,
    this.radius,
    this.loaderWidth = 3,
    this.confirmAt = 0.85,
    this.shimmer = true,
    this.shimmerDuration = const Duration(milliseconds: 2400),
    this.morphDuration = const Duration(milliseconds: 420),
    this.morphCurve = Curves.easeInOutCubic,
    this.returnDuration = const Duration(milliseconds: 420),
    this.returnCurve = Curves.easeOutCubic,
    this.minLoading = const Duration(milliseconds: 900),
  }) : assert(thumbSize > 0, 'thumbSize must be more than 0'),
       assert(padding >= 0, 'padding cannot be negative'),
       assert(loaderWidth > 0, 'loaderWidth must be more than 0'),
       assert(
         confirmAt > 0 && confirmAt <= 1,
         'confirmAt is a share of the way: more than 0, up to 1',
       );

  /// The button itself. The theme's primary colour by default.
  final Color? trackColor;

  /// The label, the loading ring and the shine. The theme's `onPrimary` by
  /// default.
  final Color? foregroundColor;

  /// What the thumb leaves behind it. A light tint of [foregroundColor] by
  /// default.
  final Color? fillColor;

  /// The part that is dragged. [foregroundColor] by default.
  final Color? thumbColor;

  /// The icon on the thumb. [trackColor] by default.
  final Color? thumbIconColor;

  /// The button once it is done.
  final Color successColor;

  /// The tick and the text on [successColor].
  final Color onSuccessColor;

  /// The text of the labels, over the theme's `titleMedium`.
  final TextStyle? textStyle;

  /// The width and height of the thumb.
  final double thumbSize;

  /// The space between the thumb and the edge of the button.
  final double padding;

  /// The corners of the button and the thumb. Fully round by default.
  final double? radius;

  /// The thickness of the loading ring.
  final double loaderWidth;

  /// How far to slide before letting go confirms, as a share of the way.
  final double confirmAt;

  /// Whether a shine runs over the label to say "slide me". It stops under
  /// "reduce motion".
  final bool shimmer;

  /// How often the shine passes.
  final Duration shimmerDuration;

  /// How long the button takes to close into a circle, and to open again.
  final Duration morphDuration;

  /// The curve of [morphDuration].
  final Curve morphCurve;

  /// How long the thumb takes to go back when it is let go too early.
  final Duration returnDuration;

  /// The curve of [returnDuration].
  final Curve returnCurve;

  /// The least time the loading shows, so quick work does not flash by.
  final Duration minLoading;

  /// The same style with some values changed.
  SlideToConfirmStyle copyWith({
    Color? trackColor,
    Color? foregroundColor,
    Color? fillColor,
    Color? thumbColor,
    Color? thumbIconColor,
    Color? successColor,
    Color? onSuccessColor,
    TextStyle? textStyle,
    double? thumbSize,
    double? padding,
    double? radius,
    double? loaderWidth,
    double? confirmAt,
    bool? shimmer,
    Duration? shimmerDuration,
    Duration? morphDuration,
    Curve? morphCurve,
    Duration? returnDuration,
    Curve? returnCurve,
    Duration? minLoading,
  }) => SlideToConfirmStyle(
    trackColor: trackColor ?? this.trackColor,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    fillColor: fillColor ?? this.fillColor,
    thumbColor: thumbColor ?? this.thumbColor,
    thumbIconColor: thumbIconColor ?? this.thumbIconColor,
    successColor: successColor ?? this.successColor,
    onSuccessColor: onSuccessColor ?? this.onSuccessColor,
    textStyle: textStyle ?? this.textStyle,
    thumbSize: thumbSize ?? this.thumbSize,
    padding: padding ?? this.padding,
    radius: radius ?? this.radius,
    loaderWidth: loaderWidth ?? this.loaderWidth,
    confirmAt: confirmAt ?? this.confirmAt,
    shimmer: shimmer ?? this.shimmer,
    shimmerDuration: shimmerDuration ?? this.shimmerDuration,
    morphDuration: morphDuration ?? this.morphDuration,
    morphCurve: morphCurve ?? this.morphCurve,
    returnDuration: returnDuration ?? this.returnDuration,
    returnCurve: returnCurve ?? this.returnCurve,
    minLoading: minLoading ?? this.minLoading,
  );
}
