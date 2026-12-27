import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/inputs/golden_crack/golden_crack.dart';
import 'package:flutils_store/inputs/golden_crack/src/crack_shape.dart';
import 'package:flutils_store/inputs/golden_crack/src/crack_surface.dart';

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

  group('the field', () {
    Future<void> field(WidgetTester tester, GoldenCrack crack) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: Center(child: crack)),
          ),
        );
    GoldenCrackStatus status(WidgetTester tester) =>
        tester.widget<CrackSurface>(find.byType(CrackSurface)).status;

    testWidgets('breaks, is mended, and is whole again when edited', (
      tester,
    ) async {
      var opened = 0;
      await field(
        tester,
        GoldenCrack.field(
          check: (text) => text == 'yes',
          wrongText: 'wrong',
          rightText: 'right',
          onRight: () => opened++,
        ),
      );
      await tester.enterText(find.byType(TextField), 'no');
      await tester.tap(find.byTooltip('Continue'));
      await tester.pumpAndSettle();
      expect(status(tester), GoldenCrackStatus.broken);
      expect(find.text('wrong'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'yes');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(status(tester), GoldenCrackStatus.mended);
      expect(find.text('right'), findsOneWidget);
      expect(opened, 1);
      await tester.enterText(find.byType(TextField), 'yes!');
      await tester.pumpAndSettle();
      expect(status(tester), GoldenCrackStatus.whole);
    });

    testWidgets('waits for a slow answer and asks once', (tester) async {
      final answer = Completer<bool>();
      var asked = 0;
      await field(
        tester,
        GoldenCrack.field(
          check: (_) {
            asked++;
            return answer.future;
          },
        ),
      );
      await tester.tap(find.byTooltip('Continue'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byTooltip('Continue'), warnIfMissed: false);
      await tester.pump();
      expect(asked, 1);
      answer.complete(true);
      await tester.pumpAndSettle();
      expect(status(tester), GoldenCrackStatus.mended);
    });

    testWidgets('can leave the page while it waits', (tester) async {
      final answer = Completer<bool>();
      var opened = 0;
      await field(
        tester,
        GoldenCrack.field(check: (_) => answer.future, onRight: () => opened++),
      );
      await tester.tap(find.byTooltip('Continue'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      answer.complete(true);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(opened, 0);
    });

    testWidgets('can be checked and emptied from anywhere', (tester) async {
      final door = GoldenCrackController();
      addTearDown(door.dispose);
      final heard = <GoldenCrackStatus>[];
      door.addListener(() => heard.add(door.status));
      expect(await door.submit(), isFalse);
      await field(
        tester,
        GoldenCrack.field(
          controller: door,
          showButton: false,
          check: (text) => text == 'yes',
        ),
      );
      expect(find.byType(IconButton), findsNothing);
      await tester.enterText(find.byType(TextField), 'no');
      expect(await door.submit(), isFalse);
      expect(door.status, GoldenCrackStatus.broken);
      await tester.enterText(find.byType(TextField), 'yes');
      expect(await door.submit(), isTrue);
      expect(heard.last, GoldenCrackStatus.mended);
      expect(door.isChecking, isFalse);
      door.reset();
      await tester.pumpAndSettle();
      expect(status(tester), GoldenCrackStatus.whole);
      expect(find.text('yes'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      expect(door.isAttached, isFalse);
    });

    testWidgets('an answer that comes after a reset is ignored', (
      tester,
    ) async {
      final door = GoldenCrackController();
      addTearDown(door.dispose);
      final answer = Completer<bool>();
      var opened = 0;
      await field(
        tester,
        GoldenCrack.field(
          controller: door,
          check: (_) => answer.future,
          onRight: () => opened++,
        ),
      );
      unawaited(door.submit());
      expect(door.isChecking, isTrue);
      door.reset();
      answer.complete(true);
      await tester.pumpAndSettle();
      expect(status(tester), GoldenCrackStatus.whole);
      expect(opened, 0);
    });

    testWidgets('a check that throws leaves the field usable', (tester) async {
      final door = GoldenCrackController();
      addTearDown(door.dispose);
      await field(
        tester,
        GoldenCrack.field(
          controller: door,
          check: (_) => throw StateError('offline'),
        ),
      );
      await expectLater(door.submit(), throwsStateError);
      await tester.pump();
      expect(door.isChecking, isFalse);
      expect(status(tester), GoldenCrackStatus.whole);
    });

    testWidgets('a full code is checked by itself, once', (tester) async {
      final asked = <String>[];
      await field(
        tester,
        GoldenCrack.field(
          length: 4,
          digitsOnly: true,
          check: (text) {
            asked.add(text);
            return text == '2468';
          },
        ),
      );
      await tester.enterText(find.byType(TextField), '246');
      expect(asked, isEmpty);
      await tester.enterText(find.byType(TextField), '24689');
      await tester.pumpAndSettle();
      expect(asked, ['2468']);
      expect(status(tester), GoldenCrackStatus.mended);
    });

    testWidgets('a code found right is not asked about again', (tester) async {
      final door = GoldenCrackController();
      addTearDown(door.dispose);
      var asked = 0;
      var opened = 0;
      await field(
        tester,
        GoldenCrack.field(
          controller: door,
          length: 4,
          check: (_) => ++asked > 0,
          onRight: () => opened++,
        ),
      );
      await tester.enterText(find.byType(TextField), '2468');
      await tester.pumpAndSettle();
      expect(await door.submit(), isTrue);
      expect((asked, opened), (1, 1));
    });

    testWidgets('after a wrong code, the next one is written over it', (
      tester,
    ) async {
      final text = TextEditingController();
      addTearDown(text.dispose);
      await field(
        tester,
        GoldenCrack.field(textController: text, length: 4, check: (_) => false),
      );
      await tester.enterText(find.byType(TextField), '1234');
      await tester.pumpAndSettle();
      expect(text.selection.textInside(text.text), '1234');
    });

    testWidgets('digits only, from any keyboard and any paste', (tester) async {
      final text = TextEditingController();
      addTearDown(text.dispose);
      await field(
        tester,
        GoldenCrack.field(
          textController: text,
          digitsOnly: true,
          check: (_) => true,
        ),
      );
      final box = tester.widget<TextField>(find.byType(TextField));
      expect(box.keyboardType, TextInputType.number);
      await tester.enterText(find.byType(TextField), 'code: ٢٤-۶8');
      expect(text.text, '2468');
      expect(text.selection.end, 4);
    });

    testWidgets('takes rules of its user', (tester) async {
      final text = TextEditingController();
      addTearDown(text.dispose);
      await field(
        tester,
        GoldenCrack.field(
          textController: text,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[a-z]'))],
          check: (_) => true,
        ),
      );
      await tester.enterText(find.byType(TextField), 'a1B2c');
      expect(text.text, 'ac');
    });

    testWidgets('its text reads on any surface', (tester) async {
      for (final (color, ink) in [
        (const Color(0xFF10204A), const Color(0xFFFFFFFF)),
        (const Color(0xFFFFF0C0), const Color(0xFF16181D)),
      ]) {
        await field(
          tester,
          GoldenCrack.field(
            check: (_) => true,
            style: GoldenCrackStyle(color: color),
          ),
        );
        final text = tester.widget<TextField>(find.byType(TextField));
        expect(text.style!.color, ink);
      }
    });
  });
}
