// Records the example of every design, frame by frame, for the pictures in the
// READMEs. Two steps, from the root of the repository:
//
//   flutter test tool/record_examples.dart
//   python tool/make_gifs.py
//
// Add `--name <design>` to the first to record one design, and its name to the
// second.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/animations/expanding_card_example.dart';
import 'package:flutils_store/animations/theme_reveal/theme_reveal.dart';
import 'package:flutils_store/animations/theme_reveal_example.dart';
import 'package:flutils_store/buttons/slide_to_confirm_example.dart';
import 'package:flutils_store/inputs/golden_crack_example.dart';
import 'package:flutils_store/inputs/sun_clock/sun_clock.dart';
import 'package:flutils_store/inputs/sun_clock_example.dart';
import 'package:flutils_store/lists/domino_list_example.dart';
import 'package:flutils_store/navigation/liquid_nav_bar_example.dart';
import 'package:flutils_store/widgets/stacked_cards_example.dart';
import 'package:flutils_store/widgets/stitched_frame_example.dart';

/// Kept in step with `make_gifs.py`: 20 frames a second.
const _frame = Duration(milliseconds: 50);
const _screen = Size(360, 740);
const _sharpness = 1.25;

final _picture = GlobalKey();
final _finger = ValueNotifier<Offset?>(null);

void main() {
  setUpAll(_loadFonts);

  _record('slide_to_confirm', const SlideToConfirmExample(), (film) async {
    final thumb = find.byIcon(Icons.arrow_forward_rounded);
    await film.wait(700);
    await film.drag(thumb, const Offset(265, 0), 900);
    await film.wait(3600);
    await film.wait(1500);
    await film.tap(find.text('Wallet'));
    await film.wait(400);
    await film.drag(thumb, const Offset(265, 0), 800);
    await film.wait(3400);
  });

  _record('liquid_nav_bar', const LiquidNavBarExample(), (film) async {
    await film.wait(600);
    for (final part in ['Search', 'You', 'Loved', 'Listen']) {
      await film.tap(find.bySemanticsLabel(RegExp('^$part')));
      await film.wait(1150);
    }
  });

  _record('expanding_card', const ExpandingCardExample(), (film) async {
    await film.wait(600);
    await film.tap(find.text('Siwa'));
    await film.wait(1400);
    await film.drag(find.text('Siwa').last, const Offset(0, 330), 900);
    await film.wait(1000);
    await film.tap(find.text('The Alps'));
    await film.wait(1300);
    await film.tap(find.byTooltip('Close'));
    await film.wait(1000);
  });

  _record('stacked_cards', const StackedCardsExample(), (film) async {
    await film.wait(600);
    await film.drag(find.text('Everyday'), const Offset(-190, 10), 500);
    await film.wait(900);
    await film.drag(find.text('Travel'), const Offset(200, 10), 500);
    await film.wait(900);
    await film.tap(find.text('Any card'));
    await film.wait(600);
    await film.drag(find.textContaining('Japan'), const Offset(200, 0), 700);
    await film.wait(700);
    await film.tap(find.byIcon(Icons.close_rounded).last);
    await film.wait(900);
    await film.tap(find.byIcon(Icons.replay_rounded));
    await film.wait(900);
  });

  _record('golden_crack', const GoldenCrackExample(), (film) async {
    final field = find.byType(TextField);
    final door = find.byIcon(Icons.arrow_forward_rounded);
    await film.wait(500);
    await film.type(field, '1234');
    await film.wait(200);
    await film.tap(door);
    await film.wait(2000);
    await film.type(field, '2468');
    await film.wait(200);
    await film.tap(door);
    await film.wait(3200);
  });

  _record('stitched_frame', const StitchedFrameExample(), (film) async {
    final button = find.byType(FilledButton);
    await film.wait(400);
    await film.tap(button);
    await film.wait(3000);
    await film.tap(button);
    await film.wait(1200);
    await film.tap(button);
    await film.wait(7600);
  });

  _record('sun_clock', const SunClockExample(), (film) async {
    await film.wait(500);
    // From the sun at half past nine, over the top, down past the horizon, and
    // the moon up to the top.
    await film.arc(find.byType(SunClockDial), 9.5, 17.6, 1900);
    await film.wait(500);
    await film.arc(find.byType(SunClockDial), 5.6, 13, 1600);
    await film.wait(900);
    await film.arc(find.byType(SunClockDial), 12, 18.4, 1000);
    await film.wait(300);
    await film.arc(find.byType(SunClockDial), 6, 9.5, 700);
    await film.wait(500);
  });

  _record('domino_list', const DominoListExample(), (film) async {
    final packs = find.byIcon(Icons.check_circle_outline_rounded);
    await film.wait(600);
    await film.tap(packs.first);
    await film.wait(2300);
    await film.tap(packs.at(2));
    await film.wait(2000);
    await film.tap(find.byIcon(Icons.undo_rounded));
    await film.wait(1500);
  });

  _record('theme_reveal', null, (film) async {
    final sky = find.byType(ThemeRevealButton).first;
    await film.wait(600);
    await film.tap(sky);
    await film.wait(1500);
    await film.tap(find.text('Star'));
    await film.wait(300);
    await film.tap(sky);
    await film.wait(1500);
    await film.tap(find.text('Diamond'));
    await film.wait(300);
    await film.tap(find.byType(ThemeRevealButton).at(1));
    await film.wait(1500);
    await film.tap(sky);
    await film.wait(1200);
  });
}

/// Records what [play] does to [example] into `build/record/<design>/`.
void _record(
  String design,
  Widget? example,
  Future<void> Function(_Film film) play,
) {
  testWidgets(design, (tester) async {
    final folder = Directory('build/record/$design');
    if (folder.existsSync()) folder.deleteSync(recursive: true);
    folder.createSync(recursive: true);
    tester.view
      ..physicalSize = _screen
      // Room for a status bar, as on a phone.
      ..padding = const FakeViewPadding(top: 24)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Tests draw shadows as solid boxes unless told otherwise.
    debugDisableShadows = false;
    try {
      await tester.pumpWidget(_Stage(example: example));
      await play(_Film(tester, folder));
      // Whatever still runs, such as a reset, ends before the page does.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox());
    } finally {
      debugDisableShadows = true;
      _finger.value = null;
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}

/// Text in tests is drawn as boxes until real fonts are loaded; these come with
/// the Flutter SDK.
Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) throw StateError('Run this with `flutter test`.');
  final fonts = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        File('$fonts/$file').readAsBytes().then(ByteData.sublistView),
      );
    }
    return loader.load();
  }

  await load('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-black.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

/// The app around the example. No [example] is the one that changes the theme.
class _Stage extends StatefulWidget {
  const _Stage({required this.example});

  final Widget? example;

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  ThemeMode _mode = ThemeMode.light;

  static const _seed = Color(0xFF4B4FC4);

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: _picture,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: _mode,
      themeAnimationDuration: Duration.zero,
      theme: ThemeData(colorSchemeSeed: _seed),
      darkTheme: ThemeData(colorSchemeSeed: _seed, brightness: Brightness.dark),
      builder: (context, page) => Stack(
        children: [
          ThemeReveal(child: page!),
          const Positioned.fill(child: IgnorePointer(child: _Finger())),
        ],
      ),
      home:
          widget.example ??
          ThemeRevealExample(onChanged: (mode) => setState(() => _mode = mode)),
    ),
  );
}

/// Where the screen is touched, so a drag can be told from an animation.
class _Finger extends StatelessWidget {
  const _Finger();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _finger,
    builder: (context, at, _) => CustomPaint(painter: _FingerPainter(at)),
  );
}

class _FingerPainter extends CustomPainter {
  const _FingerPainter(this.at);

  final Offset? at;

  @override
  void paint(Canvas canvas, Size size) {
    final at = this.at;
    if (at == null) return;
    canvas
      ..drawCircle(at, 19, Paint()..color = const Color(0x59808080))
      ..drawCircle(
        at,
        19,
        Paint()
          ..color = const Color(0xD9FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_FingerPainter old) => at != old.at;
}

/// Plays the page and keeps a picture of every frame.
class _Film {
  _Film(this._tester, this._folder);

  final WidgetTester _tester;
  final Directory _folder;
  int _count = 0;

  Future<void> wait(int milliseconds) async {
    for (var i = 0; i < milliseconds ~/ _frame.inMilliseconds; i++) {
      await _shoot();
    }
  }

  Future<void> tap(Finder target) => drag(target, Offset.zero, 150);

  /// Follows the path of the sky between two hours of a day that starts at 6 on
  /// the left and ends at 18 on the right.
  Future<void> arc(Finder sky, double from, double to, int milliseconds) async {
    final box = _tester.getRect(sky);
    Offset at(double hour) {
      final angle = (hour - 12) / 12 * math.pi;
      return Offset(
        box.center.dx + math.sin(angle) * (box.width / 2 - 40),
        box.top + box.height * 0.86 - math.cos(angle) * box.height * 0.6,
      );
    }

    final gesture = await _tester.startGesture(at(from));
    final steps = milliseconds ~/ _frame.inMilliseconds;
    for (var i = 1; i <= steps; i++) {
      final here = at(
        from + (to - from) * Curves.easeInOut.transform(i / steps),
      );
      await gesture.moveTo(here);
      _finger.value = here;
      await _shoot();
    }
    await gesture.up();
    _finger.value = null;
  }

  /// Types over what is there, one letter at a time.
  Future<void> type(Finder field, String text) async {
    for (var i = 1; i <= text.length; i++) {
      await _tester.enterText(field, text.substring(0, i));
      await wait(150);
    }
  }

  /// Slow at both ends, as a hand is.
  Future<void> drag(Finder target, Offset by, int milliseconds) async {
    final from = _tester.getCenter(target);
    final gesture = await _tester.startGesture(from);
    final steps = milliseconds ~/ _frame.inMilliseconds;
    for (var i = 1; i <= steps; i++) {
      final at = from + by * Curves.easeInOut.transform(i / steps);
      if (by != Offset.zero) await gesture.moveTo(at);
      _finger.value = at;
      await _shoot();
    }
    await gesture.up();
    _finger.value = null;
  }

  Future<void> _shoot() async {
    await _tester.pump(_frame);
    await _tester.runAsync(() async {
      final page =
          _picture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await page.toImage(pixelRatio: _sharpness);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final name = '${_count++}'.padLeft(4, '0');
      File(
        '${_folder.path}/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }
}
