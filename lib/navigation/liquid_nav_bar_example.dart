import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'liquid_nav_bar/liquid_nav_bar.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _moods[0].deep),
    darkTheme: ThemeData(
      colorSchemeSeed: _moods[0].deep,
      brightness: Brightness.dark,
    ),
    home: const LiquidNavBarExample(),
  ),
);

/// The two colours of one part of the app.
typedef _Mood = ({Color deep, Color bright});

const List<_Mood> _moods = [
  (deep: Color(0xFF5B34D6), bright: Color(0xFFB58CFF)),
  (deep: Color(0xFF0B6B8A), bright: Color(0xFF5ED6E6)),
  (deep: Color(0xFFC22A5E), bright: Color(0xFFFF9BB0)),
  (deep: Color(0xFF9A4A06), bright: Color(0xFFFFC46B)),
];

const _onPicture = Color(0xFFFFFFFF);

/// The page of the video: a small music app, moved by the bar. Every part has
/// its own colour, and the drop takes it on its way.
class LiquidNavBarExample extends StatefulWidget {
  /// Creates the page.
  const LiquidNavBarExample({super.key});

  @override
  State<LiquidNavBarExample> createState() => _LiquidNavBarExampleState();
}

class _LiquidNavBarExampleState extends State<LiquidNavBarExample> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: _Part(
          key: ValueKey(_index),
          part: words.parts[_index],
          mood: _moods[_index],
          seed: _index,
        ),
      ),
      bottomNavigationBar: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: _moods[_index].deep),
            duration: const Duration(milliseconds: 620),
            builder: (context, color, _) => LiquidNavBar(
              currentIndex: _index,
              onChanged: (index) => setState(() => _index = index),
              style: LiquidNavStyle(
                dropColor: color,
                activeIconColor: _onPicture,
              ),
              items: [
                LiquidNavItem(
                  icon: const Icon(Icons.graphic_eq_rounded),
                  label: words.parts[0].name,
                ),
                LiquidNavItem(
                  icon: const Icon(Icons.search_rounded),
                  label: words.parts[1].name,
                ),
                LiquidNavItem(
                  icon: const Icon(Icons.favorite_border_rounded),
                  activeIcon: const Icon(Icons.favorite_rounded),
                  label: words.parts[2].name,
                  badge: const Badge(),
                ),
                LiquidNavItem(
                  icon: const Icon(Icons.person_outline_rounded),
                  activeIcon: const Icon(Icons.person_rounded),
                  label: words.parts[3].name,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The words of one part of the app.
typedef _PartWords = ({
  String name,
  String title,
  String cover,
  String by,
  List<(String, String)> songs,
});

/// The words of the page, in the direction it is read.
class _Words {
  const _Words(this.parts);

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final List<_PartWords> parts;

  static const _english = _Words([
    (
      name: 'Listen',
      title: 'Good evening',
      cover: 'Night drive',
      by: 'Made for you',
      songs: [
        ('City lights', '3:42'),
        ('Slow river', '4:05'),
        ('Paper moon', '2:58'),
        ('After the rain', '3:21'),
      ],
    ),
    (
      name: 'Search',
      title: 'Find something new',
      cover: 'Deep focus',
      by: 'Popular now',
      songs: [
        ('Blue hour', '5:10'),
        ('Glass sea', '3:36'),
        ('Still water', '4:44'),
        ('Low tide', '3:02'),
      ],
    ),
    (
      name: 'Loved',
      title: 'Your favourites',
      cover: 'On repeat',
      by: '48 songs',
      songs: [
        ('First light', '3:15'),
        ('Rose garden', '2:47'),
        ('Warm hands', '3:58'),
        ('Heartbeat', '3:30'),
      ],
    ),
    (
      name: 'You',
      title: 'Your year in sound',
      cover: 'Golden days',
      by: '1,240 minutes',
      songs: [
        ('Desert road', '4:20'),
        ('Honey', '3:09'),
        ('Long shadows', '3:51'),
        ('Harvest', '2:55'),
      ],
    ),
  ]);

  static const _arabic = _Words([
    (
      name: 'استمع',
      title: 'مساء الخير',
      cover: 'طريق الليل',
      by: 'اخترناها لك',
      songs: [
        ('أضواء المدينة', '3:42'),
        ('نهر هادئ', '4:05'),
        ('قمر من ورق', '2:58'),
        ('بعد المطر', '3:21'),
      ],
    ),
    (
      name: 'بحث',
      title: 'اكتشف الجديد',
      cover: 'تركيز عميق',
      by: 'الأكثر استماعًا الآن',
      songs: [
        ('الساعة الزرقاء', '5:10'),
        ('بحر من زجاج', '3:36'),
        ('ماء ساكن', '4:44'),
        ('الجَزر', '3:02'),
      ],
    ),
    (
      name: 'المفضلة',
      title: 'أغانيك المفضلة',
      cover: 'على التكرار',
      by: '48 أغنية',
      songs: [
        ('أول الضوء', '3:15'),
        ('حديقة الورد', '2:47'),
        ('أيادٍ دافئة', '3:58'),
        ('نبضة', '3:30'),
      ],
    ),
    (
      name: 'حسابي',
      title: 'عامك مع الموسيقى',
      cover: 'أيام ذهبية',
      by: '1,240 دقيقة',
      songs: [
        ('طريق الصحراء', '4:20'),
        ('عسل', '3:09'),
        ('ظلال طويلة', '3:51'),
        ('الحصاد', '2:55'),
      ],
    ),
  ]);
}

class _Part extends StatelessWidget {
  const _Part({
    super.key,
    required this.part,
    required this.mood,
    required this.seed,
  });

  final _PartWords part;
  final _Mood mood;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            // Clear of the bar and the drop over it.
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.paddingOf(context).bottom + 48,
            ),
            children: [
              Text(
                part.title,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              _Cover(part: part, mood: mood, seed: seed),
              const SizedBox(height: 14),
              for (final (i, song) in part.songs.indexed)
                _Song(
                  title: song.$1,
                  length: song.$2,
                  mood: mood,
                  turn: seed + i * 0.8,
                  playing: i == 0,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.part, required this.mood, required this.seed});

  final _PartWords part;
  final _Mood mood;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: AspectRatio(
        aspectRatio: 1.25,
        child: CustomPaint(
          painter: _WavesPainter(mood: mood, turn: seed.toDouble()),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        part.by,
                        style: text.bodyMedium?.copyWith(color: _onPicture),
                      ),
                      Text(
                        part.cover,
                        style: text.headlineSmall?.copyWith(
                          color: _onPicture,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: _onPicture,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 30,
                      color: mood.deep,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sound as a picture: lines that swell and rest.
class _WavesPainter extends CustomPainter {
  const _WavesPainter({required this.mood, required this.turn});

  final _Mood mood;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [mood.bright, mood.deep],
          stops: const [0, 0.62],
        ).createShader(box),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width / 220;
    for (var i = 0; i < 16; i++) {
      final wave = Path();
      for (var x = 0.0; x <= size.width; x += size.width / 60) {
        final along = x / size.width;
        // Still at both sides, loud in the middle.
        final loud = math.sin(along * math.pi);
        final y =
            size.height * (0.4 + (i - 8) * 0.012) +
            math.sin(along * 7 + turn * 1.7 + i * 0.16) *
                loud *
                size.height *
                (0.05 + i * 0.013);
        x == 0 ? wave.moveTo(x, y) : wave.lineTo(x, y);
      }
      canvas.drawPath(
        wave,
        line..color = _onPicture.withValues(alpha: 0.16 + i * 0.03),
      );
    }
  }

  @override
  bool shouldRepaint(_WavesPainter old) => mood != old.mood || turn != old.turn;
}

class _Song extends StatelessWidget {
  const _Song({
    required this.title,
    required this.length,
    required this.mood,
    required this.turn,
    required this.playing,
  });

  final String title;
  final String length;
  final _Mood mood;
  final double turn;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? mood.bright : mood.deep;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox.square(
              dimension: 54,
              child: CustomPaint(
                painter: _WavesPainter(mood: mood, turn: turn),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: playing ? accent : colors.onSurface,
              ),
            ),
          ),
          if (playing) ...[
            Icon(Icons.graphic_eq_rounded, size: 20, color: accent),
            const SizedBox(width: 10),
          ],
          Text(
            length,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
