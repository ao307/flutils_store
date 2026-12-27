import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/widgets/stitched_frame/src/seam.dart';
import 'package:flutils_store/widgets/stitched_frame/stitched_frame.dart';

class _Log {
  final List<double> sewn = [];
  int stitched = 0;
  int unravelled = 0;
}

Future<void> _pump(
  WidgetTester tester,
  double progress,
  _Log log, {
  bool reduceMotion = false,
  Size size = const Size(300, 200),
  TextDirection direction = TextDirection.ltr,
  StitchedFrameStyle style = const StitchedFrameStyle(),
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: StitchedFrame(
              progress: progress,
              style: style,
              semanticLabel: 'Sending',
              onProgress: log.sewn.add,
              onStitched: () => log.stitched++,
              onUnravelled: () => log.unravelled++,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  test('a whole number of stitches goes round, on any size', () {
    for (final size in const [
      Size(300, 200),
      Size(40, 400),
      Size(20, 20),
      Size(4, 4),
    ]) {
      for (final rtl in [false, true]) {
        final seam = Seam(
          size: size,
          radius: 28,
          inset: 14,
          stitch: 15,
          gap: 8,
          rtl: rtl,
        );
        final start = seam.follow(0).at;
        final end = seam.follow(seam.count * seam.step).at;
        expect((start - end).distance, lessThan(0.5), reason: '$size $rtl');
        for (var i = 0; i < seam.count; i++) {
          final (from, to) = seam.holes(i);
          expect((Offset.zero & size).inflate(0.01).contains(from), isTrue);
          expect((Offset.zero & size).inflate(0.01).contains(to), isTrue);
        }
      }
    }
  });

  test('it runs the way the text does', () {
    Seam seam({required bool rtl}) => Seam(
      size: const Size(300, 200),
      radius: 28,
      inset: 14,
      stitch: 15,
      gap: 8,
      rtl: rtl,
    );
    expect(seam(rtl: false).follow(30).at.dx, greaterThan(150));
    expect(seam(rtl: true).follow(30).at.dx, lessThan(150));
  });

  testWidgets('the needle goes to the progress and waits', (tester) async {
    final log = _Log();
    await _pump(tester, 0, log);
    await _pump(tester, 0.5, log);
    await tester.pumpAndSettle();
    expect(log.sewn.last, 0.5);
    for (var i = 1; i < log.sewn.length; i++) {
      expect(log.sewn[i], greaterThanOrEqualTo(log.sewn[i - 1]));
    }
    expect(log.stitched, 0);
    await _pump(tester, 1, log);
    await tester.pumpAndSettle();
    expect(log.sewn.last, 1);
    expect(log.stitched, 1);
  });

  testWidgets('more progress on the way does not move the needle back', (
    tester,
  ) async {
    final log = _Log();
    await _pump(tester, 0, log);
    for (final progress in [0.2, 0.4, 0.6, 1.0]) {
      await _pump(tester, progress, log);
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle();
    for (var i = 1; i < log.sewn.length; i++) {
      expect(log.sewn[i], greaterThanOrEqualTo(log.sewn[i - 1]));
      expect(log.sewn[i] - log.sewn[i - 1], lessThan(0.15));
    }
    expect(log.stitched, 1);
  });

  testWidgets('going back takes the thread out, also after the bow', (
    tester,
  ) async {
    final log = _Log();
    await _pump(tester, 1, log);
    await _pump(tester, 0, log);
    await tester.pumpAndSettle();
    expect(log.sewn.last, 0);
    expect(log.unravelled, 1);
    expect(log.stitched, 0);
  });

  testWidgets('a cut in the middle is not reported as done', (tester) async {
    final log = _Log();
    await _pump(tester, 0, log);
    await _pump(tester, 1, log);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await _pump(tester, 0, log);
    await tester.pumpAndSettle();
    expect((log.stitched, log.unravelled), (0, 1));
  });

  testWidgets('progress on every frame does not hold the needle', (
    tester,
  ) async {
    final log = _Log();
    await _pump(tester, 1, log);
    for (var i = 1; i <= 500; i++) {
      await _pump(tester, i / 1000, log);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(log.sewn.last, closeTo(0.5, 0.05));
  });

  testWidgets('a listener may rebuild, however small the change', (
    tester,
  ) async {
    late StateSetter set;
    var progress = 0.3;
    var sewn = 0.0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            set = setState;
            return StitchedFrame(
              progress: progress,
              onProgress: (now) => setState(() => sewn = now),
              child: Text('$sewn'),
            );
          },
        ),
      ),
    );
    set(() => progress = 0.1 + 0.2);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(sewn, progress);
  });

  testWidgets('reduce motion shows the stitches at once', (tester) async {
    final log = _Log();
    await _pump(tester, 0, log, reduceMotion: true);
    await _pump(tester, 1, log, reduceMotion: true);
    await tester.pump();
    expect(log.stitched, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('no time and no bow is fine too', (tester) async {
    final log = _Log();
    const style = StitchedFrameStyle(
      bow: false,
      roundDuration: Duration.zero,
      unravelDuration: Duration.zero,
    );
    await _pump(tester, 0, log, style: style);
    await _pump(tester, 1, log, style: style);
    await tester.pumpAndSettle();
    await _pump(tester, 0, log, style: style);
    await tester.pumpAndSettle();
    expect((log.stitched, log.unravelled), (1, 1));
  });

  testWidgets('it draws on a tiny card, from right to left, half way', (
    tester,
  ) async {
    final log = _Log();
    await _pump(
      tester,
      0,
      log,
      size: const Size(20, 20),
      direction: TextDirection.rtl,
    );
    await _pump(
      tester,
      1,
      log,
      size: const Size(20, 20),
      direction: TextDirection.rtl,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader hears the progress', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, 0.4, _Log());
    expect(
      tester.getSemantics(find.byType(StitchedFrame)),
      matchesSemantics(label: 'Sending', value: '40%'),
    );
    handle.dispose();
  });

  test('a style keeps what is not changed', () {
    const style = StitchedFrameStyle(radius: 9);
    expect(style.copyWith(inset: 2).radius, 9);
    expect(style.copyWith(inset: 2).inset, 2);
    expect(style.copyWith(bow: false).bow, isFalse);
  });

  testWidgets('what is on the cloth is clear of the seam and can be read', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: StitchedFrame(
            progress: 0,
            style: StitchedFrameStyle(color: Color(0xFF10204A)),
            child: Text('here'),
          ),
        ),
      ),
    );
    final cloth = tester.getRect(find.byType(StitchedFrame));
    final text = tester.getRect(find.text('here'));
    expect(text.left - cloth.left, 36);
    final context = tester.element(find.text('here'));
    expect(DefaultTextStyle.of(context).style.color, const Color(0xFFFFFFFF));
  });

  testWidgets('a builder follows the needle', (tester) async {
    Future<void> show(double progress) => tester.pumpWidget(
      MaterialApp(
        home: StitchedFrame(
          progress: progress,
          builder: (_, sewn) => Text('${(sewn * 100).round()}'),
        ),
      ),
    );
    await show(0);
    expect(find.text('0'), findsOneWidget);
    await show(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2600));
    expect(find.text('50'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('100'), findsOneWidget);
  });

  test('it takes a child or a builder', () {
    expect(() => StitchedFrame(progress: 0), throwsAssertionError);
  });
}
