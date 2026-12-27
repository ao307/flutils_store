import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'golden_crack/golden_crack.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _glaze),
    darkTheme: ThemeData(colorSchemeSeed: _glaze, brightness: Brightness.dark),
    home: const GoldenCrackExample(),
  ),
);

const _glaze = Color(0xFF23406B);
const _glazeBroken = Color(0xFF6B2438);
const _onGlaze = Color(0xFFFFFFFF);
const _gold = Color(0xFFD9A441);

/// No time at all when the phone asks for less motion.
Duration _time(BuildContext context, int milliseconds) => Duration(
  milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : milliseconds,
);

/// The page of the video: a pottery studio's door. A wrong password breaks the
/// field, the right one mends it with gold and lets you in.
class GoldenCrackExample extends StatefulWidget {
  /// Creates the page.
  const GoldenCrackExample({super.key});

  @override
  State<GoldenCrackExample> createState() => _GoldenCrackExampleState();
}

class _GoldenCrackExampleState extends State<GoldenCrackExample> {
  final _password = TextEditingController();
  GoldenCrackStatus _status = GoldenCrackStatus.whole;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _check() => setState(
    () => _status = _password.text.trim() == '2468'
        ? GoldenCrackStatus.mended
        : GoldenCrackStatus.broken,
  );

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final broken = _status == GoldenCrackStatus.broken;
    final mended = _status == GoldenCrackStatus.mended;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF10131B) : const Color(0xFFF3EEE4),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              children: [
                _Bowl(mended: mended, dark: dark),
                const SizedBox(height: 28),
                Text(
                  mended ? words.welcome : words.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  words.hint,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                GoldenCrack(
                  status: _status,
                  style: GoldenCrackStyle(
                    color: _glaze,
                    brokenColor: _glazeBroken,
                    edgeColor: _onGlaze.withValues(alpha: 0.16),
                    gap: 5,
                    seamWidth: 3.6,
                    radius: 26,
                  ),
                  child: TextField(
                    controller: _password,
                    onSubmitted: (_) => _check(),
                    keyboardType: TextInputType.number,
                    cursorColor: _gold,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: _onGlaze,
                      letterSpacing: 6,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText: words.password,
                      hintStyle: theme.textTheme.titleMedium?.copyWith(
                        color: _onGlaze.withValues(alpha: 0.75),
                        letterSpacing: 0,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: _time(context, 260),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: AlignmentDirectional.centerStart,
                      children: [...previous, ?current],
                    ),
                    child: Text(
                      broken
                          ? words.wrong
                          : mended
                          ? words.right
                          : '',
                      key: ValueKey(_status),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: broken
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _check,
                  style: FilledButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: const Color(0xFF2A1C02),
                    padding: const EdgeInsets.all(20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(words.enter),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tea bowl on a round of light, which turns gold when the door opens.
class _Bowl extends StatelessWidget {
  const _Bowl({required this.mended, required this.dark});

  final bool mended;
  final bool dark;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: mended ? 1 : 0),
    duration: _time(context, 1400),
    curve: Curves.easeInOut,
    builder: (context, warmth, _) => AspectRatio(
      aspectRatio: 1.25,
      child: CustomPaint(
        painter: _BowlPainter(warmth: warmth, dark: dark),
      ),
    ),
  );
}

class _BowlPainter extends CustomPainter {
  const _BowlPainter({required this.warmth, required this.dark});

  final double warmth;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final calm = dark ? const Color(0xFF1E2636) : const Color(0xFFE4DAC7);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.48),
      h * 0.46,
      Paint()
        ..color = Color.lerp(
          calm,
          dark ? const Color(0xFF6A4D16) : _gold,
          warmth * (dark ? 0.9 : 0.75),
        )!,
    );
    final table = h * 0.86;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, table),
        width: w * 0.42,
        height: h * 0.05,
      ),
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    final top = h * 0.44;
    final body = Path()
      ..moveTo(w * 0.24, top)
      ..cubicTo(w * 0.25, h * 0.72, w * 0.36, h * 0.8, w * 0.42, h * 0.81)
      ..lineTo(w * 0.42, table)
      ..lineTo(w * 0.58, table)
      ..lineTo(w * 0.58, h * 0.81)
      ..cubicTo(w * 0.64, h * 0.8, w * 0.75, h * 0.72, w * 0.76, top)
      ..close();
    final box = Rect.fromLTRB(w * 0.24, top, w * 0.76, table);
    canvas
      ..drawPath(
        body,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF35588F), _glaze, Color(0xFF142744)],
            stops: [0, 0.5, 1],
          ).createShader(box),
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.5, top),
          width: w * 0.52,
          height: h * 0.13,
        ),
        Paint()..color = const Color(0xFF4A70AC),
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.5, top + h * 0.008),
          width: w * 0.48,
          height: h * 0.105,
        ),
        Paint()..color = const Color(0xFF6E8F3C),
      );
    // Steam.
    final steam = Paint()
      ..color = (dark ? _onGlaze : _glaze).withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.012;
    for (final (i, x) in [0.42, 0.5, 0.58].indexed) {
      final line = Path();
      for (var k = 0; k <= 20; k++) {
        final up = k / 20;
        final at = Offset(
          w * x + math.sin(up * math.pi * 2 + i * 1.4) * w * 0.014,
          top - h * 0.1 - up * h * (0.14 + (i == 1 ? 0.06 : 0)),
        );
        k == 0 ? line.moveTo(at.dx, at.dy) : line.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(line, steam);
    }
  }

  @override
  bool shouldRepaint(_BowlPainter old) =>
      warmth != old.warmth || dark != old.dark;
}

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.title,
    required this.welcome,
    required this.hint,
    required this.password,
    required this.wrong,
    required this.right,
    required this.enter,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final String title;
  final String welcome;
  final String hint;
  final String password;
  final String wrong;
  final String right;
  final String enter;

  static const _english = _Words(
    title: 'The clay studio',
    welcome: 'Come in, tea is ready',
    hint: 'The code of the door is 2468',
    password: 'Door code',
    wrong: 'That is not it. Nothing is broken for good.',
    right: 'Stronger where it was broken.',
    enter: 'Open the door',
  );

  static const _arabic = _Words(
    title: 'مرسم الفخار',
    welcome: 'تفضل، الشاي جاهز',
    hint: 'رمز الباب هو 2468',
    password: 'رمز الباب',
    wrong: 'ليس هذا هو الرمز. لا شيء ينكسر إلى الأبد.',
    right: 'صار أقوى حيث انكسر.',
    enter: 'افتح الباب',
  );
}
