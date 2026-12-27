import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'stitched_frame/stitched_frame.dart';

/// Runs the example by itself.
void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: _denim),
    darkTheme: ThemeData(colorSchemeSeed: _denim, brightness: Brightness.dark),
    home: const StitchedFrameExample(),
  ),
);

const _denim = Color(0xFF2C4A78);
const _orange = Color(0xFFF2A03D);
const _onDenim = Color(0xFFFFFFFF);

/// The page of the video: a holiday album sewn into a parcel as it is sent. Cut
/// the thread and it all comes out; send it again and it ends in a bow.
class StitchedFrameExample extends StatefulWidget {
  /// Creates the page.
  const StitchedFrameExample({super.key});

  @override
  State<StitchedFrameExample> createState() => _StitchedFrameExampleState();
}

enum _Sending { ready, going, cut, done }

class _StitchedFrameExampleState extends State<StitchedFrameExample> {
  static const _photos = 24;

  Timer? _upload;
  _Sending _state = _Sending.ready;
  double _progress = 0;
  double _sewn = 0;

  @override
  void dispose() {
    _upload?.cancel();
    super.dispose();
  }

  void _send() {
    // Your upload goes here.
    _upload?.cancel();
    _upload = Timer.periodic(const Duration(milliseconds: 900), (timer) {
      setState(() => _progress = math.min(1, _progress + 0.22));
      if (_progress == 1) timer.cancel();
    });
    setState(() {
      _state = _Sending.going;
      _progress = 0.12;
    });
  }

  void _cut() {
    _upload?.cancel();
    setState(() {
      _state = _Sending.cut;
      _progress = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final words = _Words.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final going = _state == _Sending.going;
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0F131A) : const Color(0xFFF4ECDF),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              children: [
                Text(
                  words.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  words.to,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                StitchedFrame(
                  progress: _progress,
                  semanticLabel: words.sending,
                  onProgress: (sewn) => setState(() => _sewn = sewn),
                  onStitched: () => setState(() => _state = _Sending.done),
                  style: const StitchedFrameStyle(
                    color: _denim,
                    threadColor: _orange,
                    radius: 34,
                    inset: 16,
                  ),
                  child: _Album(
                    photo: (_sewn * _photos).round(),
                    photos: _photos,
                    note: switch (_state) {
                      _Sending.ready => words.ready,
                      _Sending.going => words.sending,
                      _Sending.cut => words.cut,
                      _Sending.done => words.done,
                    },
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: going ? _cut : _send,
                  style: FilledButton.styleFrom(
                    backgroundColor: going
                        ? theme.colorScheme.surfaceContainerHighest
                        : _orange,
                    foregroundColor: going
                        ? theme.colorScheme.onSurface
                        : const Color(0xFF2B1800),
                    padding: const EdgeInsets.all(20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(
                    going
                        ? words.stop
                        : _state == _Sending.ready
                        ? words.send
                        : words.again,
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

/// What is on the cloth: a print of the sea, and how far it has got.
class _Album extends StatelessWidget {
  const _Album({required this.photo, required this.photos, required this.note});

  final int photo;
  final int photos;
  final String note;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 36, 36, 56),
      child: Column(
        children: [
          Transform.rotate(
            angle: -0.035,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: _onDenim,
                borderRadius: BorderRadius.all(Radius.circular(6)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x4D000000),
                    offset: Offset(0, 8),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(10, 10, 10, 30),
                child: AspectRatio(
                  aspectRatio: 1.3,
                  child: CustomPaint(painter: _SeaPainter()),
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
          Text(
            '$photo / $photos',
            textDirection: TextDirection.ltr,
            style: text.displaySmall?.copyWith(
              color: _onDenim,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            note,
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: _onDenim),
          ),
        ],
      ),
    );
  }
}

class _SeaPainter extends CustomPainter {
  const _SeaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7FD0E8), Color(0xFFFDE7C2)],
          ).createShader(Offset.zero & size),
      )
      ..drawCircle(
        Offset(w * 0.72, h * 0.3),
        h * 0.12,
        Paint()..color = const Color(0xFFFFF6DA),
      );
    for (final (i, color) in const [
      Color(0xFF2F9DB8),
      Color(0xFF1F7F9E),
      Color(0xFF17607F),
    ].indexed) {
      final wave = Path()..moveTo(0, h);
      for (var k = 0; k <= 40; k++) {
        wave.lineTo(
          w * k / 40,
          h * (0.56 + i * 0.12) + math.sin(k * 0.55 + i * 2) * h * 0.018,
        );
      }
      canvas.drawPath(
        wave
          ..lineTo(w, h)
          ..close(),
        Paint()..color = color,
      );
    }
    // A sail.
    canvas
      ..drawPath(
        Path()
          ..moveTo(w * 0.34, h * 0.26)
          ..lineTo(w * 0.34, h * 0.58)
          ..lineTo(w * 0.5, h * 0.58)
          ..close(),
        Paint()..color = _onDenim,
      )
      ..drawPath(
        Path()
          ..moveTo(w * 0.24, h * 0.61)
          ..lineTo(w * 0.52, h * 0.61)
          ..lineTo(w * 0.47, h * 0.69)
          ..lineTo(w * 0.29, h * 0.69)
          ..close(),
        Paint()..color = const Color(0xFFE4572E),
      );
  }

  @override
  bool shouldRepaint(_SeaPainter old) => false;
}

/// The words of the page, in the direction it is read.
class _Words {
  const _Words({
    required this.title,
    required this.to,
    required this.ready,
    required this.sending,
    required this.cut,
    required this.done,
    required this.send,
    required this.stop,
    required this.again,
  });

  factory _Words.of(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? _arabic : _english;

  final String title;
  final String to;
  final String ready;
  final String sending;
  final String cut;
  final String done;
  final String send;
  final String stop;
  final String again;

  static const _english = _Words(
    title: 'A parcel of summer',
    to: 'For grandma, with love',
    ready: 'Photos, ready to go',
    sending: 'Sewing it up',
    cut: 'The thread came out',
    done: 'Tied and on its way',
    send: 'Send the album',
    stop: 'Cut the thread',
    again: 'Send it again',
  );

  static const _arabic = _Words(
    title: 'طرد من الصيف',
    to: 'إلى جدتي، مع حبي',
    ready: 'الصور جاهزة للإرسال',
    sending: 'نخيطها الآن',
    cut: 'انفك الخيط',
    done: 'ربطناها وهي في الطريق',
    send: 'أرسل الألبوم',
    stop: 'اقطع الخيط',
    again: 'أرسله مرة أخرى',
  );
}
