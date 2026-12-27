import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The light at one moment of the day.
///
/// The sun rises at 6:00, stands highest at 12:00 and sets at 18:00; the moon
/// does the same through the night.
@immutable
class SunLight {
  /// The light [minutes] after midnight. [rtl] makes the sun rise on the right,
  /// where the page starts.
  const SunLight(this.minutes, {this.rtl = false});

  /// Minutes after midnight, 0 to 1440, with parts of a minute.
  final double minutes;

  /// Whether it rises on the right.
  final bool rtl;

  /// Minutes in a day.
  static const double day = 1440;

  /// The time to the minute.
  TimeOfDay get time {
    final whole = minutes.round() % day.toInt();
    return TimeOfDay(hour: whole ~/ 60, minute: whole % 60);
  }

  /// Whether the moon is up, not the sun.
  bool get isNight => sunHeight < 0;

  /// How high the sun is: 1 at noon, 0 at the horizon, -1 at midnight.
  double get sunHeight => -math.cos(minutes / day * 2 * math.pi);

  /// How high what shines now is, sun or moon: 0 at the horizon, 1 at its top.
  double get height => sunHeight.abs();

  /// Where what shines now is across the sky: -1 at the left, 1 at the right.
  double get across {
    final way = math.sin(minutes / day * 2 * math.pi);
    return (isNight ? way : -way) * (rtl ? -1 : 1);
  }

  /// How strong the light is, 0 to 1. Nothing at the horizon, which is what
  /// hides the shadows as the sun hands over to the moon.
  double get strength =>
      const Interval(0.02, 0.35, curve: Curves.easeOut).transform(height) *
      (isNight ? 0.6 : 1);

  /// How far, and which way, something throws its shadow for each unit of its
  /// height. Long when the light is low, up to [longest].
  Offset shadow({double longest = 5}) {
    final low = math.max(height, 0.12);
    final long = math.min(longest, math.sqrt(1 - low * low) / low);
    // It always falls a little towards the reader, as on a table.
    return Offset(-across.sign * long * across.abs(), 0.45 + 0.55 * height);
  }

  /// The top of the sky.
  Color get skyTop => _sky(const [
    Color(0xFF0A1030),
    Color(0xFF3B3F8F),
    Color(0xFF2E86DE),
    Color(0xFF1D7FE0),
  ]);

  /// The sky at the horizon.
  Color get skyBottom => _sky(const [
    Color(0xFF27306B),
    Color(0xFFFF9E6D),
    Color(0xFFB9E4F7),
    Color(0xFFA6DDF8),
  ]);

  /// A colour to lay thinly over a page, so that it stands in the same light:
  /// warm at both ends of the day, blue at night, nothing at noon.
  Color get wash {
    final warm = (1 - (sunHeight.abs() / 0.5)).clamp(0.0, 1.0);
    final night = (-sunHeight).clamp(0.0, 1.0);
    return Color.lerp(
      const Color(0xFF1B2A6B).withValues(alpha: 0.42 * night),
      const Color(0xFFFF8A3D).withValues(alpha: 0.2),
      warm,
    )!;
  }

  /// From night, through the horizon, to day.
  Color _sky(List<Color> colors) {
    const stops = [-0.35, 0.02, 0.4, 1.0];
    final at = sunHeight;
    if (at <= stops.first) return colors.first;
    for (var i = 1; i < stops.length; i++) {
      if (at <= stops[i]) {
        return Color.lerp(
          colors[i - 1],
          colors[i],
          (at - stops[i - 1]) / (stops[i] - stops[i - 1]),
        )!;
      }
    }
    return colors.last;
  }

  @override
  bool operator ==(Object other) =>
      other is SunLight && minutes == other.minutes && rtl == other.rtl;

  @override
  int get hashCode => Object.hash(minutes, rtl);
}
