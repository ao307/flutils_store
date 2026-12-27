import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'expanding_card/expanding_card.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF0B6B8A)),
    darkTheme: ThemeData(
      colorSchemeSeed: const Color(0xFF0B6B8A),
      brightness: Brightness.dark,
    ),
    home: const ExpandingCardExample(),
  ),
);

const _onPicture = Color(0xFFFFFFFF);

/// The page of the video: places to travel to. Each card grows into the page of
/// its place, and goes back when it is pulled down.
class ExpandingCardExample extends StatelessWidget {
  /// Creates the page.
  const ExpandingCardExample({super.key});

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: words.places.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 18),
              itemBuilder: (context, index) => index == 0
                  ? _Heading(words: words)
                  : _PlaceCard(words: words, place: words.places[index - 1]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.words});

  final _Words words;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          words.title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          words.subtitle,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.words, required this.place});

  final _Words words;
  final _Place place;

  @override
  Widget build(BuildContext context) => ExpandingCard(
    style: ExpandingCardStyle(
      radius: 32,
      shadow: [
        BoxShadow(
          color: place.scene.land.withValues(alpha: 0.28),
          offset: const Offset(0, 12),
          blurRadius: 28,
        ),
      ],
    ),
    pageBuilder: (context, close) =>
        _PlacePage(words: words, place: place, onClose: close),
    child: _Cover(place: place),
  );
}

/// What the card shows, and what its page starts with: the same widget at the
/// same proportions, which is what makes the two read as one.
class _Cover extends StatelessWidget {
  const _Cover({required this.place});

  final _Place place;

  /// The width of the cover for each unit of height.
  static const double shape = 0.98;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AspectRatio(
      aspectRatio: shape,
      child: CustomPaint(
        painter: _ScenePainter(place.scene),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                place.country,
                style: text.bodyLarge?.copyWith(color: _onPicture),
              ),
              Text(
                place.name,
                style: text.displaySmall?.copyWith(
                  color: _onPicture,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlacePage extends StatelessWidget {
  const _PlacePage({
    required this.words,
    required this.place,
    required this.onClose,
  });

  final _Words words;
  final _Place place;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width;
    // On a wide screen the text keeps to the middle.
    final side = math.max(24.0, (wide - 520) / 2);
    return Scaffold(
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(
              bottom: 32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _Cover(place: place),
              Padding(
                padding: EdgeInsets.fromLTRB(side, 24, side, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Facts(words: words, place: place),
                    const SizedBox(height: 24),
                    Text(
                      place.story,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.7),
                    ),
                    const SizedBox(height: 24),
                    for (final (i, stop) in place.stops.indexed)
                      _Stop(
                        number: i + 1,
                        title: stop,
                        color: place.scene.land,
                      ),
                  ],
                ),
              ),
            ],
          ),
          PositionedDirectional(
            top: MediaQuery.paddingOf(context).top + 12,
            end: 16,
            child: IconButton(
              tooltip: words.close,
              onPressed: onClose,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0x73000000),
                foregroundColor: _onPicture,
              ),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.words, required this.place});

  final _Words words;
  final _Place place;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _Fact(value: place.days, label: words.days),
      _Fact(value: place.weather, label: words.weather),
      _Fact(value: place.price, label: words.price),
    ],
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.number, required this.title, required this.color});

  final int number;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  '$number',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: _onPicture,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The colours and the shape of a drawn landscape.
class _Scene {
  const _Scene({
    required this.sky,
    required this.glow,
    required this.sun,
    required this.far,
    required this.land,
    required this.peaks,
    required this.turn,
  });

  final Color sky;
  final Color glow;
  final Color sun;
  final Color far;
  final Color land;

  /// Sharp mountains, or soft dunes.
  final bool peaks;
  final double turn;
}

/// A sky, a sun, and four lines of land, each nearer and darker.
class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.scene);

  final _Scene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [scene.sky, scene.glow],
          stops: const [0, 0.62],
        ).createShader(box),
    );
    final sun = Offset(size.width * 0.66, size.height * 0.34);
    canvas
      ..drawCircle(
        sun,
        size.width * 0.21,
        Paint()..color = scene.sun.withValues(alpha: 0.25),
      )
      ..drawCircle(sun, size.width * 0.13, Paint()..color = scene.sun);
    for (var layer = 0; layer < 4; layer++) {
      final land = Path()..moveTo(0, size.height);
      for (var i = 0; i <= 240; i++) {
        final along = i / 240;
        land.lineTo(
          along * size.width,
          size.height * (0.5 + layer * 0.12) -
              _height(along, layer) * size.height,
        );
      }
      land
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        land,
        Paint()..color = Color.lerp(scene.far, scene.land, layer / 3)!,
      );
    }
  }

  double _height(double along, int layer) {
    final at = along * (3 + layer) + scene.turn + layer * 1.7;
    if (!scene.peaks) return 0.07 * math.sin(at) + 0.02 * math.sin(at * 2.3);
    // A triangle wave with a smaller one on it: ridges.
    double ridge(double x) => (2 * (x - (x + 0.5).floorToDouble())).abs();
    return 0.24 * ridge(at * 0.6) + 0.03 * ridge(at * 1.9) - 0.09;
  }

  @override
  bool shouldRepaint(_ScenePainter old) => scene != old.scene;
}

class _Place {
  const _Place({
    required this.scene,
    required this.name,
    required this.country,
    required this.days,
    required this.weather,
    required this.price,
    required this.story,
    required this.stops,
  });

  final _Scene scene;
  final String name;
  final String country;
  final String days;
  final String weather;
  final String price;
  final String story;
  final List<String> stops;
}

const _siwa = _Scene(
  sky: Color(0xFF3B2A63),
  glow: Color(0xFFFF9A62),
  sun: Color(0xFFFFE3B0),
  far: Color(0xFFD9733F),
  land: Color(0xFF6B2A1E),
  peaks: false,
  turn: 0.4,
);
const _alps = _Scene(
  sky: Color(0xFF12657F),
  glow: Color(0xFFBFE8E4),
  sun: Color(0xFFFFFFFF),
  far: Color(0xFF6FAFB6),
  land: Color(0xFF0C3B45),
  peaks: true,
  turn: 0.3,
);
const _fuji = _Scene(
  sky: Color(0xFF5A2A6E),
  glow: Color(0xFFFFB3C1),
  sun: Color(0xFFFF5D73),
  far: Color(0xFFB0628F),
  land: Color(0xFF3A1B4A),
  peaks: true,
  turn: 1.15,
);

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.title,
    required this.subtitle,
    required this.days,
    required this.weather,
    required this.price,
    required this.close,
    required this.places,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final String title;
  final String subtitle;
  final String days;
  final String weather;
  final String price;
  final String close;
  final List<_Place> places;

  static const _english = _Words(
    title: 'Where to next?',
    subtitle: 'Three places worth the way',
    days: 'days',
    weather: 'weather',
    price: 'from',
    close: 'Close',
    places: [
      _Place(
        scene: _siwa,
        name: 'Siwa',
        country: 'Egypt',
        days: '4',
        weather: '27°',
        price: r'$180',
        story:
            'Salt lakes you float on, springs under the palms, and dunes that '
            'go on until the sky. Come for the quiet, stay for the stars.',
        stops: [
          'Sunset over the dunes',
          'A swim in Cleopatra spring',
          'The old mud town of Shali',
        ],
      ),
      _Place(
        scene: _alps,
        name: 'The Alps',
        country: 'Switzerland',
        days: '6',
        weather: '12°',
        price: r'$940',
        story:
            'Red trains climb through snow to lakes that look painted. Walk '
            'an hour from any station and you have a valley to yourself.',
        stops: [
          'The train to the top',
          'A night in a mountain hut',
          'Breakfast by the lake',
        ],
      ),
      _Place(
        scene: _fuji,
        name: 'Fuji',
        country: 'Japan',
        days: '5',
        weather: '18°',
        price: r'$1,120',
        story:
            'Five lakes hold the mountain upside down at dawn. In spring the '
            'whole shore turns pink for a week.',
        stops: [
          'Dawn at lake Kawaguchi',
          'The red pagoda',
          'A hot spring with a view',
        ],
      ),
    ],
  );

  static const _arabic = _Words(
    title: 'إلى أين هذه المرة؟',
    subtitle: 'ثلاثة أماكن تستحق السفر',
    days: 'أيام',
    weather: 'الطقس',
    price: 'تبدأ من',
    close: 'إغلاق',
    places: [
      _Place(
        scene: _siwa,
        name: 'سيوة',
        country: 'مصر',
        days: '4',
        weather: '27°',
        price: r'$180',
        story:
            'بحيرات ملح تطفو فوقها، وعيون ماء تحت النخيل، وكثبان تمتد حتى '
            'السماء. تأتي من أجل الهدوء، وتبقى من أجل النجوم.',
        stops: [
          'الغروب فوق الكثبان',
          'السباحة في عين كليوباترا',
          'مدينة شالي القديمة',
        ],
      ),
      _Place(
        scene: _alps,
        name: 'جبال الألب',
        country: 'سويسرا',
        days: '6',
        weather: '12°',
        price: r'$940',
        story:
            'قطارات حمراء تصعد وسط الثلج إلى بحيرات كأنها مرسومة. امشِ ساعة '
            'من أي محطة وستجد واديًا لك وحدك.',
        stops: ['القطار إلى القمة', 'ليلة في كوخ جبلي', 'الإفطار على البحيرة'],
      ),
      _Place(
        scene: _fuji,
        name: 'فوجي',
        country: 'اليابان',
        days: '5',
        weather: '18°',
        price: r'$1,120',
        story:
            'خمس بحيرات تعكس الجبل عند الفجر. وفي الربيع يتحول الشاطئ كله إلى '
            'اللون الوردي لأسبوع واحد.',
        stops: [
          'الفجر عند بحيرة كاواغوتشي',
          'الباغودا الحمراء',
          'ينبوع ساخن بإطلالة',
        ],
      ),
    ],
  );
}
