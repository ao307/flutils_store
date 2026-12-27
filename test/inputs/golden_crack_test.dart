import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/inputs/golden_crack/golden_crack.dart';
import 'package:flutils_store/inputs/golden_crack/src/crack_shape.dart';

Future<void> _pump(
  WidgetTester tester,
  GoldenCrackStatus status, {
  bool reduceMotion = false,
  bool haptics = true,
  double width = 320,
  ValueChanged<GoldenCrackStatus>? onSettled,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: GoldenCrack(
              status: status,
              haptics: haptics,
              onSettled: onSettled,
              child: const TextField(),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  test('the pieces cover the surface and nothing more', () {
    for (final size in const [Size(320, 64), Size(90, 90), Size(60, 300)]) {
      for (var seed = 0; seed < 25; seed++) {
        for (final cracks in [3, 7, 16]) {
          final shape = CrackShape(
            size: size,
            radius: 16,
            hit: Offset(size.width * 0.75, size.height * 0.4),
            cracks: cracks,
            seed: seed,
          );
          expect(shape.shards, hasLength(cracks));
          var missed = 0;
          var seen = 0;
          for (var x = 4.5; x < size.width; x += 7) {
            for (var y = 4.5; y < size.height; y += 7) {
              if (!shape.surface.contains(Offset(x, y))) continue;
              seen++;
              final on = shape.shards
                  .where((shard) => shard.path.contains(Offset(x, y)))
                  .length;
              if (on != 1) missed++;
            }
          }
          expect(
            missed / seen,
            lessThan(0.02),
            reason: '$size seed $seed cracks $cracks: $missed of $seen',
          );
        }
      }
    }
  });

  test('the same seed always breaks the same way', () {
    CrackShape shape(int seed) => CrackShape(
      size: const Size(300, 60),
      radius: 20,
      hit: const Offset(200, 30),
      cracks: 7,
      seed: seed,
    );
    expect(shape(3).rays, shape(3).rays);
    expect(shape(3).rays, isNot(shape(4).rays));
  });

  testWidgets('it breaks, is mended, and says when each has ended', (
    tester,
  ) async {
    final settled = <GoldenCrackStatus>[];
    await _pump(tester, GoldenCrackStatus.whole, onSettled: settled.add);
    await _pump(tester, GoldenCrackStatus.broken, onSettled: settled.add);
    await tester.pump(const Duration(milliseconds: 200));
    expect(settled, isEmpty);
    await tester.pumpAndSettle();
    expect(settled, [GoldenCrackStatus.broken]);
    await tester.enterText(find.byType(TextField), 'still works');
    await _pump(tester, GoldenCrackStatus.mended, onSettled: settled.add);
    await tester.pumpAndSettle();
    expect(settled, [GoldenCrackStatus.broken, GoldenCrackStatus.mended]);
    expect(find.text('still works'), findsOneWidget);
  });

  testWidgets('a move cut short is not reported', (tester) async {
    final settled = <GoldenCrackStatus>[];
    await _pump(tester, GoldenCrackStatus.whole, onSettled: settled.add);
    await _pump(tester, GoldenCrackStatus.broken, onSettled: settled.add);
    await tester.pump(const Duration(milliseconds: 150));
    await _pump(tester, GoldenCrackStatus.mended, onSettled: settled.add);
    await tester.pumpAndSettle();
    expect(settled, [GoldenCrackStatus.mended]);
  });

  testWidgets('reduce motion changes it at once', (tester) async {
    final settled = <GoldenCrackStatus>[];
    await _pump(
      tester,
      GoldenCrackStatus.whole,
      reduceMotion: true,
      onSettled: settled.add,
    );
    await _pump(
      tester,
      GoldenCrackStatus.broken,
      reduceMotion: true,
      onSettled: settled.add,
    );
    await tester.pump();
    expect(settled, [GoldenCrackStatus.broken]);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the phone knocks only when it breaks, and only if asked', (
    tester,
  ) async {
    final knocks = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') knocks.add(call.arguments);
        return null;
      },
    );
    await _pump(tester, GoldenCrackStatus.whole);
    await _pump(tester, GoldenCrackStatus.broken);
    await tester.pumpAndSettle();
    await _pump(tester, GoldenCrackStatus.mended);
    await tester.pumpAndSettle();
    expect(knocks, hasLength(1));
    await _pump(tester, GoldenCrackStatus.broken, haptics: false);
    await tester.pumpAndSettle();
    expect(knocks, hasLength(1));
  });

  testWidgets('the look the theme gives to fields does not cover it', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          inputDecorationTheme: const InputDecorationTheme(
            filled: true,
            enabledBorder: OutlineInputBorder(),
          ),
        ),
        home: const Scaffold(body: GoldenCrack(child: TextField())),
      ),
    );
    final decoration = tester
        .widget<InputDecorator>(find.byType(InputDecorator))
        .decoration;
    expect(decoration.filled, isFalse);
    expect(decoration.enabledBorder, InputBorder.none);
  });

  testWidgets('it can leave the page in the middle, or have no room', (
    tester,
  ) async {
    await _pump(tester, GoldenCrackStatus.whole);
    await _pump(tester, GoldenCrackStatus.broken, width: 0);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('a style keeps what is not changed, and refuses what cannot be', () {
    const style = GoldenCrackStyle(radius: 9, cracks: 5);
    expect(style.copyWith(gap: 2).radius, 9);
    expect(style.copyWith(gap: 2).gap, 2);
    expect(style.copyWith(cracks: 6).cracks, 6);
    expect(() => GoldenCrackStyle(cracks: 2), throwsAssertionError);
  });
}
