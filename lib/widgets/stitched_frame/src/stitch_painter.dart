import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'seam.dart';
import 'stitched_frame_style.dart';

/// Draws the cloth under the content.
class ClothPainter extends CustomPainter {
  /// Creates the painter.
  const ClothPainter({
    required this.color,
    required this.ink,
    required this.style,
  });

  /// The cloth.
  final Color color;

  /// The threads of the cloth.
  final Color ink;

  /// Everything else.
  final StitchedFrameStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final cloth = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(style.radius),
    );
    for (final drop in style.shadow) {
      canvas.drawRRect(cloth.shift(drop.offset), drop.toPaint());
    }
    canvas.drawRRect(cloth, Paint()..color = color);
    if (style.weave) _drawWeave(canvas, size, cloth);
  }

  void _drawWeave(Canvas canvas, Size size, RRect cloth) {
    final line = Paint()
      ..color = ink.withValues(alpha: 0.055)
      ..strokeWidth = 1;
    canvas
      ..save()
      ..clipRRect(cloth);
    for (var x = -size.height; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ClothPainter old) =>
      color != old.color || ink != old.ink || style != old.style;
}

/// Draws the seam as far as it goes, and what is at its end, over the content:
/// the needle passes above it.
class StitchPainter extends CustomPainter {
  /// Creates the painter; it draws again whenever a part moves.
  StitchPainter({
    required this.sewn,
    required this.bow,
    required this.thread,
    required this.ink,
    required this.style,
    required this.unravelling,
    required this.rtl,
    required this.seamFor,
  }) : super(repaint: Listenable.merge([sewn, bow]));

  /// How much of the way round is sewn, 0 to 1.
  final ValueListenable<double> sewn;

  /// How far the bow is tied, 0 to 1.
  final ValueListenable<double> bow;

  /// The thread.
  final Color thread;

  /// The holes.
  final Color ink;

  /// Everything else.
  final StitchedFrameStyle style;

  /// Whether the thread is coming out, with no needle on it.
  final bool unravelling;

  /// Whether it runs from right to left.
  final bool rtl;

  /// The holes for a size; kept by whoever creates this.
  final Seam Function(Size size) seamFor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final seam = seamFor(size);
    final at = sewn.value * seam.count;
    final full = math.min(at.floor(), seam.count);
    final hole = Paint()..color = ink.withValues(alpha: 0.3);
    for (var i = 0; i < seam.count; i++) {
      final (from, to) = seam.holes(i);
      canvas
        ..drawCircle(from, style.threadWidth * 0.36, hole)
        ..drawCircle(to, style.threadWidth * 0.36, hole);
    }
    for (var i = 0; i < full; i++) {
      _drawStitch(canvas, seam, i, 1);
    }
    final part = at - full;
    if (full < seam.count && at > 0) {
      if (part > 0) {
        _drawStitch(canvas, seam, full, (part / seam.share).clamp(0.0, 1.0));
      }
      unravelling
          ? _drawLoose(canvas, seam, at)
          : _drawNeedle(canvas, seam, at);
    }
    if (bow.value > 0) _drawBow(canvas, seam);
  }

  void _drawStitch(Canvas canvas, Seam seam, int index, double part) {
    final (from, to) = seam.holes(index);
    final middle = Offset.lerp(from, to, 0.5)!;
    // Each one leans off the line, as a hand leaves it.
    final lean = style.slant * (rtl ? -1 : 1);
    Offset turned(Offset point) {
      final off = point - middle;
      return middle + Offset.fromDirection(off.direction + lean, off.distance);
    }

    final a = turned(from);
    _drawThread(
      canvas,
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(
          Offset.lerp(a, turned(to), part)!.dx,
          Offset.lerp(a, turned(to), part)!.dy,
        ),
    );
  }

  /// A thread is a shadow, the thread, and a light along its back.
  void _drawThread(Canvas canvas, Path path) {
    final wide = style.threadWidth;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(
        path.shift(Offset(0, wide * 0.4)),
        line
          ..strokeWidth = wide
          ..color = const Color(0x38000000),
      )
      ..drawPath(path, line..color = thread)
      ..drawPath(
        path.shift(Offset(0, -wide * 0.18)),
        line
          ..strokeWidth = wide * 0.3
          ..color = const Color(0x66FFFFFF),
      );
  }

  /// The needle dips under the cloth between two stitches and comes up again;
  /// the thread follows it in a loop that is pulled tight.
  void _drawNeedle(Canvas canvas, Seam seam, double at) {
    final phase = at - at.floor();
    final tip = seam.follow(at * seam.step);
    // 0 while it lies on the cloth, 1 at the deepest.
    final under = phase < seam.share
        ? 0.0
        : math.sin((phase - seam.share) / (1 - seam.share) * math.pi);
    final lift = math.sin(phase * math.pi);
    final outward = rtl ? -1 : 1;
    final angle = tip.way.direction + outward * (0.16 + 0.3 * lift);
    final back = Offset.fromDirection(angle + math.pi);
    final length = style.needleLength;
    final eye = tip.at + back * length;

    final last = phase < seam.share ? tip.at : seam.holes(at.floor()).$2;
    final slack = 10 + 16 * math.sin(phase * math.pi);
    final side = Offset(-tip.way.dy, tip.way.dx) * -outward.toDouble();
    _drawThread(
      canvas,
      Path()
        ..moveTo(last.dx, last.dy)
        ..cubicTo(
          last.dx + side.dx * slack + tip.way.dx * slack,
          last.dy + side.dy * slack + tip.way.dy * slack,
          eye.dx + side.dx * slack - back.dx * slack * 0.4,
          eye.dy + side.dy * slack - back.dy * slack * 0.4,
          eye.dx,
          eye.dy,
        ),
    );

    final wide = style.threadWidth * 1.35;
    final across = Offset(-back.dy, back.dx);
    // What is under the cloth is not drawn.
    final front = tip.at + back * (length * 0.62 * under);
    final thin = under == 0 ? 0.0 : wide * 0.36 * under;
    final steel = Path()
      ..moveTo(front.dx + across.dx * thin, front.dy + across.dy * thin)
      ..lineTo(
        (tip.at + back * length * 0.7 + across * wide * 0.5).dx,
        (tip.at + back * length * 0.7 + across * wide * 0.5).dy,
      )
      ..lineTo((eye + across * wide * 0.5).dx, (eye + across * wide * 0.5).dy)
      ..arcToPoint(
        eye - across * wide * 0.5,
        radius: Radius.circular(wide * 0.5),
      )
      ..lineTo(
        (tip.at + back * length * 0.7 - across * wide * 0.5).dx,
        (tip.at + back * length * 0.7 - across * wide * 0.5).dy,
      )
      ..lineTo(front.dx - across.dx * thin, front.dy - across.dy * thin)
      ..close();
    final slot = eye - back * wide * 1.3;
    canvas
      ..drawPath(
        steel.shift(Offset(0, 3 + 5 * lift)),
        Paint()
          ..color = const Color(0x3D000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..drawPath(steel, Paint()..color = style.needleColor)
      ..drawLine(
        front - across * wide * 0.12,
        eye - across * wide * 0.2,
        Paint()
          ..color = const Color(0xCCFFFFFF)
          ..strokeWidth = wide * 0.22,
      )
      ..drawLine(
        slot + back * wide * 0.6,
        slot - back * wide * 0.6,
        Paint()
          ..color = thread
          ..strokeWidth = wide * 0.42
          ..strokeCap = StrokeCap.round,
      );
  }

  /// The end of a thread that is being pulled out: it whips about.
  void _drawLoose(Canvas canvas, Seam seam, double at) {
    final phase = at - at.floor();
    final from = phase < seam.share
        ? seam.follow(at * seam.step).at
        : seam.holes(at.floor()).$2;
    final way = seam.follow(at * seam.step).way;
    final side = Offset(-way.dy, way.dx) * (rtl ? 1 : -1);
    // It leans into the card, where there is room for it.
    final along = way * 0.75 + side * 0.65;
    final across = Offset(-along.dy, along.dx);
    final path = Path()..moveTo(from.dx, from.dy);
    for (var k = 1; k <= 18; k++) {
      final far = k / 18;
      final point =
          from +
          along * (54 * far) +
          across * (math.sin(at * 2.2 + far * 7) * 11 * far);
      path.lineTo(point.dx, point.dy);
    }
    _drawThread(canvas, path);
  }

  void _drawBow(Canvas canvas, Seam seam) {
    final knot = seam.follow(0).at;
    final grown = bow.value;
    final size = style.threadWidth * 6.4;
    // The loops open one after the other, then the ends drop.
    double after(double from) => Curves.easeOutBack.transform(
      ((grown - from) / (1 - from)).clamp(0.0, 1.0),
    );
    for (final (sign, open) in [(-1.0, after(0)), (1.0, after(0.2))]) {
      if (open <= 0) continue;
      final reach = size * open;
      _drawThread(
        canvas,
        Path()
          ..moveTo(knot.dx, knot.dy)
          ..cubicTo(
            knot.dx + sign * reach * 0.5,
            knot.dy - reach * 1.0,
            knot.dx + sign * reach * 1.6,
            knot.dy - reach * 0.55,
            knot.dx + sign * reach * 1.25,
            knot.dy + reach * 0.05,
          )
          ..cubicTo(
            knot.dx + sign * reach * 1.0,
            knot.dy + reach * 0.4,
            knot.dx + sign * reach * 0.4,
            knot.dy + reach * 0.2,
            knot.dx,
            knot.dy,
          ),
      );
      final drop = size * after(0.35);
      if (drop <= 0) continue;
      _drawThread(
        canvas,
        Path()
          ..moveTo(knot.dx, knot.dy)
          ..quadraticBezierTo(
            knot.dx + sign * drop * 0.15,
            knot.dy + drop * 0.7,
            knot.dx + sign * drop * 0.75,
            knot.dy + drop * 1.15,
          ),
      );
    }
    final tight = style.threadWidth * 1.05 * math.min(1, grown * 4);
    canvas
      ..drawCircle(
        knot + Offset(0, tight * 0.3),
        tight,
        Paint()..color = const Color(0x38000000),
      )
      ..drawCircle(knot, tight, Paint()..color = thread)
      ..drawCircle(
        knot - Offset(tight * 0.25, tight * 0.3),
        tight * 0.35,
        Paint()..color = const Color(0x66FFFFFF),
      );
  }

  @override
  bool shouldRepaint(StitchPainter old) =>
      thread != old.thread ||
      ink != old.ink ||
      style != old.style ||
      unravelling != old.unravelling ||
      rtl != old.rtl;
}
