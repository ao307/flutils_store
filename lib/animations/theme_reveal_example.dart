import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme_reveal/theme_reveal.dart';

/// Runs the example by itself.
void main() => runApp(const _App());

class _App extends StatefulWidget {
  const _App();

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  ThemeMode _mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    themeMode: _mode,
    // The reveal is the animation; Flutter's own fade would run under it.
    themeAnimationDuration: Duration.zero,
    theme: ThemeData(colorSchemeSeed: _dusk),
    darkTheme: ThemeData(colorSchemeSeed: _dusk, brightness: Brightness.dark),
    builder: (context, page) => ThemeReveal(child: page!),
    home: ThemeRevealExample(onChanged: (mode) => setState(() => _mode = mode)),
  );
}

const _dusk = Color(0xFF4B4FC4);
const _onPicture = Color(0xFFFFFFFF);

/// The page of the video: a sky that turns from day to night as the theme does,
/// with the button as its sun and its moon.
///
/// It needs a [ThemeReveal] above it, as any page with the button does.
class ThemeRevealExample extends StatefulWidget {
  /// Creates the page.
  const ThemeRevealExample({super.key, required this.onChanged});

  /// Called with the mode to change the app to.
  final ValueChanged<ThemeMode> onChanged;

  @override
  State<ThemeRevealExample> createState() => _ThemeRevealExampleState();
}

class _ThemeRevealExampleState extends State<ThemeRevealExample> {
  int _shape = 0;

  static const List<ThemeRevealShape> _shapes = [
    ThemeRevealStyle.circle,
    ThemeRevealStyle.diamond,
    ThemeRevealStyle.star,
  ];

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final style = ThemeRevealStyle(
      duration: const Duration(milliseconds: 900),
      shape: _shapes[_shape],
    );
    final title = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _Sky(
                  dark: dark,
                  greeting: dark ? words.night : words.day,
                  hint: words.hint,
                  child: ThemeRevealButton(
                    size: 92,
                    color: _onPicture,
                    tooltip: words.change,
                    style: style,
                    buttonStyle: IconButton.styleFrom(
                      backgroundColor: _onPicture.withValues(alpha: 0.18),
                      padding: const EdgeInsets.all(28),
                    ),
                    onChanged: widget.onChanged,
                  ),
                ),
                const SizedBox(height: 28),
                Text(words.shape, style: title),
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final (i, name) in words.shapes.indexed)
                      ButtonSegment(value: i, label: Text(name)),
                  ],
                  selected: {_shape},
                  onSelectionChanged: (chosen) =>
                      setState(() => _shape = chosen.single),
                ),
                const SizedBox(height: 28),
                Text(words.yourIcon, style: title),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    ThemeRevealButton(
                      size: 30,
                      tooltip: words.change,
                      style: style,
                      buttonStyle: _tile(context),
                      lightIcon: const Icon(Icons.wb_sunny_rounded),
                      darkIcon: const Icon(Icons.nightlight_round),
                      onChanged: widget.onChanged,
                    ),
                    ThemeRevealButton(
                      size: 30,
                      tooltip: words.change,
                      style: style,
                      buttonStyle: _tile(context),
                      iconBuilder: (context, moon) => RotationTransition(
                        turns: AlwaysStoppedAnimation(moon / 2),
                        child: const Icon(Icons.contrast_rounded),
                      ),
                      onChanged: widget.onChanged,
                    ),
                    ThemeRevealButton(
                      size: 30,
                      tooltip: words.change,
                      style: style,
                      buttonStyle: _tile(context),
                      lightIcon: const Icon(Icons.lightbulb_rounded),
                      darkIcon: const Icon(Icons.lightbulb_outline_rounded),
                      onChanged: widget.onChanged,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static ButtonStyle _tile(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton.styleFrom(
      backgroundColor: colors.surfaceContainerHigh,
      foregroundColor: colors.onSurface,
      padding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    );
  }
}

class _Sky extends StatelessWidget {
  const _Sky({
    required this.dark,
    required this.greeting,
    required this.hint,
    required this.child,
  });

  final bool dark;
  final String greeting;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(36),
      child: CustomPaint(
        painter: _SkyPainter(dark: dark),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 56, 24, 28),
          child: Column(
            children: [
              child,
              const SizedBox(height: 72),
              Text(
                greeting,
                textAlign: TextAlign.center,
                style: text.headlineMedium?.copyWith(
                  color: _onPicture,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: _onPicture),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The same hills by day and by night. The change between them is not here: it
/// is the theme change itself, spreading over the page.
class _SkyPainter extends CustomPainter {
  const _SkyPainter({required this.dark});

  final bool dark;

  static const _day = [Color(0xFF2F7FD6), Color(0xFFF7B08A)];
  static const _night = [Color(0xFF0B0E2A), Color(0xFF4B3A8C)];
  static const _dayHills = [Color(0xFFC46A7C), Color(0xFF5C2F62)];
  static const _nightHills = [Color(0xFF2A2563), Color(0xFF0E0F2C)];

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? _night : _day,
          stops: const [0, 0.75],
        ).createShader(box),
    );
    if (dark) {
      // The same number each time, so the stars stay where they are.
      final place = math.Random(7);
      for (var i = 0; i < 46; i++) {
        canvas.drawCircle(
          Offset(
            place.nextDouble() * size.width,
            place.nextDouble() * size.height * 0.6,
          ),
          0.6 + place.nextDouble() * 1.3,
          Paint()
            ..color = _onPicture.withValues(
              alpha: 0.35 + place.nextDouble() * 0.6,
            ),
        );
      }
    }
    final hills = dark ? _nightHills : _dayHills;
    for (var layer = 0; layer < 3; layer++) {
      final hill = Path()..moveTo(0, size.height);
      for (var i = 0; i <= 60; i++) {
        final along = i / 60;
        hill.lineTo(
          along * size.width,
          size.height *
              (0.6 +
                  layer * 0.1 -
                  0.05 * math.sin(along * (4 + layer) + layer * 2.1)),
        );
      }
      hill
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        hill,
        Paint()..color = Color.lerp(hills[0], hills[1], layer / 2)!,
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => dark != old.dark;
}

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.day,
    required this.night,
    required this.hint,
    required this.change,
    required this.shape,
    required this.shapes,
    required this.yourIcon,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final String day;
  final String night;
  final String hint;
  final String change;
  final String shape;
  final List<String> shapes;
  final String yourIcon;

  static const _english = _Words(
    day: 'Good morning',
    night: 'Good night',
    hint: 'Tap the sun or the moon',
    change: 'Switch theme',
    shape: 'How it spreads',
    shapes: ['Circle', 'Diamond', 'Star'],
    yourIcon: 'Or with an icon of yours',
  );

  static const _arabic = _Words(
    day: 'صباح الخير',
    night: 'تصبح على خير',
    hint: 'اضغط على الشمس أو القمر',
    change: 'تبديل المظهر',
    shape: 'شكل الانتشار',
    shapes: ['دائرة', 'معين', 'نجمة'],
    yourIcon: 'أو بأيقونة من اختيارك',
  );
}
