import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'sun_clock/sun_clock.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _leaf),
    darkTheme: ThemeData(colorSchemeSeed: _leaf, brightness: Brightness.dark),
    home: const SunClockExample(),
  ),
);

const _leaf = Color(0xFF2F7D4F);

/// The page of the video: a table in a garden, seen from above. Drag the sun to
/// the hour you want, and see where the shade will be.
class SunClockExample extends StatefulWidget {
  /// Creates the page.
  const SunClockExample({super.key});

  @override
  State<SunClockExample> createState() => _SunClockExampleState();
}

class _SunClockExampleState extends State<SunClockExample> {
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 30);
  int _table = 1;

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0F1512) : const Color(0xFFF3F1E9),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SunClock(
              time: _time,
              onChanged: (time) => setState(() => _time = time),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(
                    words.title,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SunClockDial(
                    semanticLabel: words.title,
                    child: _Time(time: words.time(_time)),
                  ),
                  const SizedBox(height: 16),
                  _Garden(
                    chosen: _table,
                    names: words.tables,
                    onChosen: (table) => setState(() => _table = table),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      backgroundColor: _leaf,
                      foregroundColor: const Color(0xFFFFFFFF),
                      padding: const EdgeInsets.all(20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      textStyle: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text('${words.book} ${words.time(_time)}'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The hour, low in the sky and always readable.
class _Time extends StatelessWidget {
  const _Time({required this.time});

  final String time;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.only(top: 56),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x99101C33),
          borderRadius: BorderRadius.circular(40),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: const Color(0xFFFFFFFF),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The garden from above. Everything in it stands at its own height.
class _Garden extends StatelessWidget {
  const _Garden({
    required this.chosen,
    required this.names,
    required this.onChosen,
  });

  final int chosen;
  final List<String> names;
  final ValueChanged<int> onChosen;

  /// Where the trees are, how wide and how high: shares of the garden's width.
  static const _trees = [
    (Alignment(-0.88, -0.92), 0.3, 0.1),
    (Alignment(0.94, -0.35), 0.24, 0.08),
    (Alignment(-0.7, 0.96), 0.2, 0.065),
  ];

  static const _tables = [
    Alignment(0.12, -0.72),
    Alignment(-0.3, 0.12),
    Alignment(0.5, 0.74),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final light = SunClock.lightOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: AspectRatio(
        aspectRatio: 1.12,
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth;
            return CustomPaint(
              painter: _GroundPainter(dark: dark, wash: light.wash),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (i, at) in _tables.indexed)
                    Align(
                      alignment: at,
                      child: _Table(
                        size: wide * 0.27,
                        name: names[i],
                        chosen: chosen == i,
                        onTap: () => onChosen(i),
                      ),
                    ),
                  for (final (at, size, height) in _trees)
                    Align(
                      alignment: at,
                      child: IgnorePointer(
                        child: _Tree(size: wide * size, height: wide * height),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GroundPainter extends CustomPainter {
  const _GroundPainter({required this.dark, required this.wash});

  final bool dark;
  final Color wash;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()..color = dark ? const Color(0xFF55654F) : const Color(0xFFD9E3BE),
    );
    // Stone slabs.
    final line = Paint()
      ..color = (dark ? const Color(0xFF000000) : const Color(0xFF6E7F4C))
          .withValues(alpha: 0.16)
      ..strokeWidth = 1.5;
    final slab = size.width / 6;
    for (var row = 0; row * slab < size.height; row++) {
      canvas.drawLine(
        Offset(0, row * slab),
        Offset(size.width, row * slab),
        line,
      );
      for (var i = 0; i < 7; i++) {
        final x = (i + (row.isEven ? 0 : 0.5)) * slab;
        canvas.drawLine(
          Offset(x, row * slab),
          Offset(x, (row + 1) * slab),
          line,
        );
      }
    }
    canvas.drawRect(box, Paint()..color = wash);
  }

  @override
  bool shouldRepaint(_GroundPainter old) =>
      dark != old.dark || wash != old.wash;
}

class _Table extends StatelessWidget {
  const _Table({
    required this.size,
    required this.name,
    required this.chosen,
    required this.onTap,
  });

  final double size;
  final String name;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: chosen,
      child: GestureDetector(
        onTap: onTap,
        child: SunClockShadow(
          height: size * 0.18,
          radius: size,
          child: SizedBox.square(
            dimension: size,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: chosen ? _leaf : const Color(0xFFFFFBF2),
                border: Border.all(
                  color: chosen
                      ? const Color(0xFFFFFFFF)
                      : colors.outlineVariant,
                  width: chosen ? 3 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: chosen
                          ? const Color(0xFFFFFFFF)
                          : const Color(0xFF26332A),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tree extends StatelessWidget {
  const _Tree({required this.size, required this.height});

  final double size;
  final double height;

  @override
  Widget build(BuildContext context) => SunClockShadow(
    height: height,
    radius: size,
    child: SizedBox.square(
      dimension: size,
      child: const CustomPaint(painter: _CrownPainter()),
    ),
  );
}

/// Leaves in rings, lighter towards the top of the tree.
class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    for (final (ring, color) in const [
      Color(0xFF2B6E45),
      Color(0xFF3B8A57),
      Color(0xFF57A56B),
    ].indexed) {
      final reach = size.width / 2 * (0.76 - ring * 0.25);
      final leaf = size.width * (0.14 - ring * 0.012);
      final paint = Paint()..color = color;
      canvas.drawCircle(middle, reach, paint);
      final count = 11 - ring * 3;
      for (var i = 0; i < count; i++) {
        canvas.drawCircle(
          middle + Offset.fromDirection(i / count * 2 * math.pi + ring, reach),
          leaf,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CrownPainter old) => false;
}

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.title,
    required this.book,
    required this.tables,
    required this.morning,
    required this.evening,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final String title;
  final String book;
  final List<String> tables;
  final String morning;
  final String evening;

  String time(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = '${time.minute}'.padLeft(2, '0');
    return '$hour:$minute ${time.period == DayPeriod.am ? morning : evening}';
  }

  static const _english = _Words(
    title: 'A table in the garden',
    book: 'Book for',
    tables: ['Rose', 'Olive', 'Fig'],
    morning: 'AM',
    evening: 'PM',
  );

  static const _arabic = _Words(
    title: 'طاولة في الحديقة',
    book: 'احجز الساعة',
    tables: ['الورد', 'الزيتون', 'التين'],
    morning: 'ص',
    evening: 'م',
  );
}
