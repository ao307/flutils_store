import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A bank card, ready to go in a pile. It is a picture of one: it keeps and
/// sends nothing.
///
/// ```dart
/// StackedBankCard(
///   bank: 'My Bank',
///   number: '**** 4821',
///   holder: 'Sara Ali',
///   expiry: '08/29',
///   color: Colors.indigo,
/// )
/// ```
///
/// It takes the width it is given and the proportions of a real card, and
/// grows taller when large text needs it. In a dialog, which asks its content
/// how wide it would like to be, put it in a `SizedBox` with a width.
class StackedBankCard extends StatelessWidget {
  /// Creates a card with the given texts.
  const StackedBankCard({
    super.key,
    required this.bank,
    required this.number,
    this.holder,
    this.expiry,
    this.color,
    this.endColor,
    this.textColor,
    this.logo,
    this.radius = 22,
    this.padding = const EdgeInsets.all(22),
    this.shadow = true,
  }) : assert(radius >= 0, 'radius cannot be negative');

  /// The name at the top.
  final String bank;

  /// The number, always read from left to right. Show the last digits only.
  final String number;

  /// The name of its owner, at the bottom.
  final String? holder;

  /// The month and year it ends, at the bottom, from left to right.
  final String? expiry;

  /// The colour at the top; your theme's primary colour by default.
  final Color? color;

  /// The colour at the bottom; a deeper [color] by default.
  final Color? endColor;

  /// The colour of the texts. By default white or near black, whichever reads
  /// better, and the card is made a little deeper or lighter when neither reads
  /// well. Give it to keep [color] and [endColor] exactly as they are.
  final Color? textColor;

  /// Any widget for the top corner, in place of the contactless waves.
  final Widget? logo;

  /// How round the corners are.
  final double radius;

  /// The space between the edge and the texts.
  final EdgeInsetsGeometry padding;

  /// Whether it casts a soft shadow of its own colour.
  final bool shadow;

  /// Width over height of every bank card, by the ISO standard.
  static const double _proportion = 85.6 / 53.98;

  /// The width when nothing around the card limits it.
  static const double _freeWidth = 340;

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF14161C);

  /// The contrast that small text needs, by WCAG.
  static const double _readable = 4.5;

  static Color _deeper(Color color) {
    final hsl = HSLColor.fromColor(color);
    // A light card only gets a hint of it, or its two ends would need two
    // different text colours.
    final keep = color.computeLuminance() > 0.35 ? 0.88 : 0.62;
    return hsl
        .withHue((hsl.hue + 24) % 360)
        .withLightness(hsl.lightness * keep)
        .toColor();
  }

  static double _contrast(Color one, Color other) {
    final a = one.computeLuminance() + 0.05;
    final b = other.computeLuminance() + 0.05;
    return a > b ? a / b : b / a;
  }

  /// How well [ink] reads where it reads worst.
  static double _worst(Color ink, Color top, Color bottom) =>
      math.min(_contrast(ink, top), _contrast(ink, bottom));

  /// The three colours of the card. When neither ink reads on it, the card
  /// moves away from the better one, a little at a time, until it does.
  static (Color top, Color bottom, Color ink) _readableColors(
    Color top,
    Color bottom,
  ) {
    final onWhite = _worst(_white, top, bottom);
    final onBlack = _worst(_black, top, bottom);
    final ink = onWhite >= onBlack ? _white : _black;
    final away = ink == _white ? _black : _white;
    var (first, last) = (top, bottom);
    for (var step = 1; _worst(ink, first, last) < _readable; step++) {
      final amount = math.min(1.0, step * 0.04);
      first = Color.lerp(top, away, amount)!;
      last = Color.lerp(bottom, away, amount)!;
    }
    return (first, last, ink);
  }

  @override
  Widget build(BuildContext context) {
    final wanted = color ?? Theme.of(context).colorScheme.primary;
    final wantedEnd = endColor ?? _deeper(wanted);
    final given = textColor;
    final (top, bottom, ink) = given == null
        ? _readableColors(wanted, wantedEnd)
        : (wanted, wantedEnd, given);
    final text = Theme.of(context).textTheme;
    final small = text.bodyMedium?.copyWith(color: ink);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : math.max(constraints.minWidth, _freeWidth);
        return Container(
          constraints: BoxConstraints(
            minWidth: width,
            maxWidth: width,
            minHeight: width / _proportion,
          ),
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [top, bottom],
            ),
            boxShadow: [
              if (shadow)
                BoxShadow(
                  color: bottom.withValues(alpha: 0.28),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bank,
                      style: text.titleMedium?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  logo ?? Icon(Icons.contactless_outlined, color: ink),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: CustomPaint(
                    size: const Size(42, 30),
                    painter: const _ChipPainter(),
                  ),
                ),
              ),
              Text(
                number,
                textDirection: TextDirection.ltr,
                textAlign: Directionality.of(context) == TextDirection.rtl
                    ? TextAlign.right
                    : TextAlign.left,
                style: text.titleLarge?.copyWith(
                  color: ink,
                  letterSpacing: 2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text(holder ?? '', style: small)),
                  if (expiry != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      expiry!,
                      textDirection: TextDirection.ltr,
                      style: small,
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The metal contact, with the lines that split it into pads.
class _ChipPainter extends CustomPainter {
  const _ChipPainter();

  static const _metal = [Color(0xFFF6E3A8), Color(0xFFD0A545)];
  static const _line = Color(0x66593F0B);

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final chip = RRect.fromRectAndRadius(area, const Radius.circular(7));
    canvas.drawRRect(
      chip,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _metal,
        ).createShader(area),
    );
    final line = Paint()
      ..color = _line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final core = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: area.center,
        width: size.width * 0.36,
        height: size.height * 0.56,
      ),
      const Radius.circular(4),
    );
    canvas
      ..drawRRect(core, line)
      ..drawLine(
        Offset(0, area.center.dy),
        Offset(core.left, area.center.dy),
        line,
      )
      ..drawLine(
        Offset(core.right, area.center.dy),
        Offset(size.width, area.center.dy),
        line,
      )
      ..drawLine(
        Offset(area.center.dx, 0),
        Offset(area.center.dx, core.top),
        line,
      )
      ..drawLine(
        Offset(area.center.dx, core.bottom),
        Offset(area.center.dx, size.height),
        line,
      );
  }

  @override
  bool shouldRepaint(_ChipPainter oldDelegate) => false;
}
