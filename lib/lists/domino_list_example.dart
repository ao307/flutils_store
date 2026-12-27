import 'package:flutter/material.dart';

import 'domino_list/domino_list.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _red),
    darkTheme: ThemeData(colorSchemeSeed: _red, brightness: Brightness.dark),
    home: const DominoListExample(),
  ),
);

const _red = Color(0xFFD23B3B);

/// The page of the video: what is left to pack for a trip, as a row of
/// dominoes. Pack one, and the rest go down and up again.
class DominoListExample extends StatefulWidget {
  /// Creates the page.
  const DominoListExample({super.key});

  @override
  State<DominoListExample> createState() => _DominoListExampleState();
}

class _DominoListExampleState extends State<DominoListExample> {
  static const _all = [0, 1, 2, 3, 4, 5, 6];

  late List<int> _left;
  late List<int> _packed;

  void _pack(int thing) => setState(() {
    _left = [..._left.where((other) => other != thing)];
    _packed = [..._packed, thing];
  });

  void _undo() => setState(() {
    _packed = _packed.sublist(0, _packed.length - 1);
    _left = [..._all.where((thing) => !_packed.contains(thing))];
  });

  @override
  void initState() {
    super.initState();
    _left = _all;
    _packed = const [];
  }

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? const Color(0xFFF5EFE2) : const Color(0xFF17231D);
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0E1D18) : const Color(0xFFBFD8C6),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                words.title,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                _left.isEmpty
                                    ? words.done
                                    : '${words.packed} '
                                          '\u2066${_packed.length} / ${_all.length}\u2069',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filled(
                          onPressed: _packed.isEmpty ? null : _undo,
                          tooltip: words.undo,
                          icon: const Icon(Icons.undo_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor: _red,
                            foregroundColor: const Color(0xFFFFFFFF),
                            padding: const EdgeInsets.all(14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  sliver: SliverDominoList<int>(
                    items: _left,
                    style: const DominoListStyle(spacing: 14),
                    itemBuilder: (context, thing, _) => _Domino(
                      pips: _Words.counts[thing],
                      name: words.things[thing],
                      action: words.pack,
                      onPacked: () => _pack(thing),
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

/// A domino lying on its side: how many on one half, of what on the other.
class _Domino extends StatelessWidget {
  const _Domino({
    required this.pips,
    required this.name,
    required this.action,
    required this.onPacked,
  });

  final int pips;
  final String name;
  final String action;
  final VoidCallback onPacked;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final face = dark ? const Color(0xFF36443D) : const Color(0xFFFFFAEE);
    final side = dark ? const Color(0xFF1B2420) : const Color(0xFFD9CCAE);
    final ink = dark ? const Color(0xFFFFF7E6) : const Color(0xFF1C1C1C);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: side,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        // The thickness of the tile.
        padding: const EdgeInsets.only(bottom: 5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: face,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 8, 11),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 48,
                  child: CustomPaint(
                    painter: _PipsPainter(count: pips, color: ink),
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 2,
                  height: 44,
                  child: ColoredBox(color: ink.withValues(alpha: 0.22)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onPacked,
                  tooltip: '$action $name',
                  color: ink,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PipsPainter extends CustomPainter {
  const _PipsPainter({required this.count, required this.color});

  final int count;
  final Color color;

  static const _places = {
    1: [Offset(0.5, 0.5)],
    2: [Offset(0.2, 0.2), Offset(0.8, 0.8)],
    3: [Offset(0.2, 0.2), Offset(0.5, 0.5), Offset(0.8, 0.8)],
    4: [Offset(0.2, 0.2), Offset(0.8, 0.2), Offset(0.2, 0.8), Offset(0.8, 0.8)],
    5: [
      Offset(0.2, 0.2),
      Offset(0.8, 0.2),
      Offset(0.5, 0.5),
      Offset(0.2, 0.8),
      Offset(0.8, 0.8),
    ],
    6: [
      Offset(0.2, 0.17),
      Offset(0.8, 0.17),
      Offset(0.2, 0.5),
      Offset(0.8, 0.5),
      Offset(0.2, 0.83),
      Offset(0.8, 0.83),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    // A single one is red, as on an old set.
    final paint = Paint()..color = count == 1 ? _red : color;
    for (final place in _places[count]!) {
      canvas.drawCircle(
        Offset(place.dx * size.width, place.dy * size.height),
        size.width * (count == 1 ? 0.15 : 0.1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PipsPainter old) =>
      count != old.count || color != old.color;
}

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.title,
    required this.packed,
    required this.done,
    required this.undo,
    required this.pack,
    required this.things,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  /// How many of each thing.
  static const counts = [1, 5, 6, 2, 4, 3, 1];

  final String title;
  final String packed;
  final String done;
  final String undo;
  final String pack;
  final List<String> things;

  static const _english = _Words(
    title: 'Left to pack',
    packed: 'In the bag:',
    done: 'All packed. Off you go!',
    undo: 'Take the last one out',
    pack: 'Pack',
    things: [
      'Passport',
      'T-shirts',
      'Pairs of socks',
      'Chargers',
      'Rolls of film',
      'Good books',
      'Straw hat',
    ],
  );

  static const _arabic = _Words(
    title: 'باقي للحقيبة',
    packed: 'في الحقيبة:',
    done: 'كل شيء جاهز، رحلة سعيدة!',
    undo: 'أخرج آخر غرض',
    pack: 'ضع في الحقيبة:',
    things: [
      'جواز السفر',
      'قمصان',
      'أزواج جوارب',
      'شواحن',
      'أفلام للكاميرا',
      'كتب جميلة',
      'قبعة قش',
    ],
  );
}
