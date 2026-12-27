import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The body of the button: a bar that closes into a circle with a ring turning
/// in it, and opens again. Painted, so nothing around it is laid out again.
class SlideTrackPainter extends CustomPainter {
  /// Creates the painter for one moment.
  const SlideTrackPainter({
    required this.color,
    required this.fillColor,
    required this.ringColor,
    required this.focusColor,
    required this.closed,
    required this.slid,
    required this.ring,
    required this.turn,
    required this.thumbSize,
    required this.padding,
    required this.radius,
    required this.ringWidth,
    required this.rtl,
  });

  /// The body.
  final Color color;

  /// What the thumb leaves behind it.
  final Color fillColor;

  /// The loading ring.
  final Color ringColor;

  /// The line around it when the keyboard is on it, or null.
  final Color? focusColor;

  /// 0 is the whole bar, 1 the circle.
  final double closed;

  /// How far the thumb has gone, 0 to 1.
  final double slid;

  /// How visible the ring is, 0 to 1.
  final double ring;

  /// The turn of the ring, 0 to 1.
  final double turn;

  /// The side of the thumb.
  final double thumbSize;

  /// The space around the thumb.
  final double padding;

  /// The corners, or null for fully round.
  final double? radius;

  /// The thickness of the ring.
  final double ringWidth;

  /// Whether the thumb starts on the right.
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = math.min(thumbSize + padding * 2, size.width);
    final width = size.width + (circle - size.width) * closed;
    final height = size.height + (circle - size.height) * closed;
    final center = size.center(Offset.zero);
    final open = radius ?? height / 2;
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: height),
      Radius.circular(open + (circle / 2 - open) * closed),
    );
    canvas.drawRRect(body, Paint()..color = color);

    if (closed < 1 && slid > 0) {
      final travel = math.max(0.0, size.width - circle);
      final reach = circle + travel * slid;
      final left = rtl ? size.width - reach : 0.0;
      canvas
        ..save()
        ..clipRRect(body)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, 0, reach, size.height),
            Radius.circular(radius ?? size.height / 2),
          ),
          Paint()
            ..color = fillColor.withValues(alpha: fillColor.a * (1 - closed)),
        )
        ..restore();
    }

    if (ring > 0) {
      // The gap opens and closes as it turns, so it reads as work, not as a
      // picture that rotates.
      final sweep = math.pi * (0.9 + 0.5 * math.sin(turn * 2 * math.pi));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: circle / 2 - padding * 2),
        turn * 4 * math.pi,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = ringWidth
          ..color = ringColor.withValues(alpha: ringColor.a * ring),
      );
    }

    final focus = focusColor;
    if (focus != null) {
      canvas.drawRRect(
        body.inflate(3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = focus,
      );
    }
  }

  @override
  bool shouldRepaint(SlideTrackPainter old) =>
      color != old.color ||
      fillColor != old.fillColor ||
      ringColor != old.ringColor ||
      focusColor != old.focusColor ||
      closed != old.closed ||
      slid != old.slid ||
      ring != old.ring ||
      turn != old.turn ||
      thumbSize != old.thumbSize ||
      padding != old.padding ||
      radius != old.radius ||
      ringWidth != old.ringWidth ||
      rtl != old.rtl;
}

/// A tick that draws itself.
class SlideTickPainter extends CustomPainter {
  /// Creates the tick, [drawn] from 0 to 1.
  const SlideTickPainter({required this.color, required this.drawn});

  /// The line.
  final Color color;

  /// How much of it is there.
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawn <= 0) return;
    final tick = Path()
      ..moveTo(size.width * 0.14, size.height * 0.54)
      ..lineTo(size.width * 0.4, size.height * 0.78)
      ..lineTo(size.width * 0.86, size.height * 0.26);
    final line = tick.computeMetrics().single;
    canvas.drawPath(
      line.extractPath(0, line.length * drawn),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = size.width * 0.13
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(SlideTickPainter old) =>
      color != old.color || drawn != old.drawn;
}
