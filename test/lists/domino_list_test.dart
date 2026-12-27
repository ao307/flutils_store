import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/lists/domino_list/domino_list.dart';
import 'package:flutils_store/lists/domino_list/src/tumble.dart';

Future<void> _pump(
  WidgetTester tester,
  List<int> items, {
  bool reduceMotion = false,
  DominoListStyle style = const DominoListStyle(),
  VoidCallback? onSettled,
  ValueChanged<int>? onTap,
  void Function(int item)? onBuilt,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(
        body: DominoList<int>(
          items: items,
          idOf: (item) => item,
          style: style,
          onSettled: onSettled,
          itemBuilder: (context, item, index) {
            onBuilt?.call(item);
            return GestureDetector(
              onTap: () => onTap?.call(item),
              child: ColoredBox(
                color: Colors.amber,
                child: SizedBox(
                  height: 60,
                  width: double.infinity,
                  child: Text('tile $item'),
                ),
              ),
            );
          },
        ),
      ),
    ),
  ),
);

double _tall(WidgetTester tester, int item) =>
    tester.getRect(find.text('tile $item')).height;

double _top(WidgetTester tester, int item) =>
    tester.getTopLeft(find.text('tile $item')).dy;

void main() {
  test('no tile jumps from one frame to the next, even when cut short', () {
    final first = Tumble(const DominoListStyle(), last: 5);
    for (var cut = 0.0; cut < first.duration.inMilliseconds; cut += 60) {
      for (var order = 0; order <= 5; order++) {
        final tile = Tile<int>(id: 0, item: 0, index: 0, order: order);
        final leaving = Tile<int>(
          id: 1,
          item: 1,
          index: 1,
          order: order,
          leaving: true,
        );
        for (final was in [tile, leaving]) {
          final next = Tumble(const DominoListStyle(), last: 5);
          final then = Tile<int>(
            id: was.id,
            item: 0,
            index: 0,
            leaving: was.leaving,
            order: was.leaving ? null : 3,
            lean: first.lean(was, cut),
            open: first.open(was, cut),
          );
          expect(next.lean(then, 0), closeTo(first.lean(was, cut), 1e-6));
          expect(next.open(then, 0), closeTo(first.open(was, cut), 1e-6));
          var before = next.lean(then, 0);
          for (var at = 4.0; at < next.duration.inMilliseconds; at += 4) {
            final now = next.lean(then, at);
            expect((now - before).abs(), lessThan(0.09), reason: '$cut $at');
            before = now;
          }
        }
      }
    }
  });

  test('everything has ended when the time is up', () {
    for (final last in [0, 1, 4, 10]) {
      final tumble = Tumble(const DominoListStyle(), last: last);
      final end = tumble.duration.inMicroseconds / 1000;
      for (var order = 0; order <= last; order++) {
        final tile = Tile<int>(id: 0, item: 0, index: 0, order: order);
        final gone = Tile<int>(
          id: 0,
          item: 0,
          index: 0,
          order: order,
          leaving: true,
        );
        expect(tumble.lean(tile, end), closeTo(0, 1e-6));
        expect(tumble.open(gone, end), closeTo(0, 1e-6));
      }
    }
  });

  testWidgets('the ones after it fall in turn and stand up without it', (
    tester,
  ) async {
    var settled = 0;
    await _pump(tester, [0, 1, 2, 3, 4], onSettled: () => settled++);
    final places = [for (var i = 0; i < 5; i++) _top(tester, i)];
    await _pump(tester, [0, 2, 3, 4], onSettled: () => settled++);
    await tester.pump(const Duration(milliseconds: 330));
    final full = _tall(tester, 0);
    expect(_tall(tester, 1), lessThan(full * 0.6));
    expect(_tall(tester, 1), lessThan(_tall(tester, 2)));
    expect(_tall(tester, 2), lessThan(_tall(tester, 3)));
    expect(settled, 0);
    await tester.pumpAndSettle();
    expect(settled, 1);
    expect(find.text('tile 1'), findsNothing);
    expect(_top(tester, 0), places[0]);
    expect(_top(tester, 2), places[1]);
    expect(_top(tester, 4), places[3]);
    expect(_tall(tester, 4), full);
  });

  testWidgets('a second one can go while the first is falling', (tester) async {
    var settled = 0;
    await _pump(tester, [0, 1, 2, 3, 4], onSettled: () => settled++);
    await _pump(tester, [0, 2, 3, 4], onSettled: () => settled++);
    await tester.pump(const Duration(milliseconds: 500));
    await _pump(tester, [0, 2, 4], onSettled: () => settled++);
    await tester.pump(const Duration(milliseconds: 100));
    await _pump(tester, [2, 4], onSettled: () => settled++);
    await tester.pumpAndSettle();
    expect(settled, 1);
    expect(find.textContaining('tile'), findsNWidgets(2));
    expect(_top(tester, 2), 0);
  });

  testWidgets('one that comes back while it leaves is one tile, not two', (
    tester,
  ) async {
    await _pump(tester, [0, 1, 2]);
    await _pump(tester, [0, 2]);
    await tester.pump(const Duration(milliseconds: 600));
    await _pump(tester, [0, 1, 2]);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('tile 1'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_top(tester, 1), 72);
    expect(_top(tester, 2), 144);
  });

  testWidgets('one that is leaving cannot be touched', (tester) async {
    final taps = <int>[];
    await _pump(tester, [0, 1], onTap: taps.add);
    await _pump(tester, [1], onTap: taps.add);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(taps, isEmpty);
    await tester.tapAt(const Offset(200, 40));
    expect(taps, [1]);
  });

  testWidgets('the ones past the reach slide up standing', (tester) async {
    const style = DominoListStyle(reach: 1);
    await _pump(tester, [0, 1, 2, 3], style: style);
    final full = _tall(tester, 3);
    await _pump(tester, [1, 2, 3], style: style);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      expect(_tall(tester, 3), closeTo(full, 0.01));
    }
    await tester.pumpAndSettle();
    expect(_top(tester, 3), 144);
  });

  testWidgets('reduce motion simply takes it out', (tester) async {
    var settled = 0;
    await _pump(tester, [0, 1, 2], reduceMotion: true);
    await _pump(tester, [0, 2], reduceMotion: true, onSettled: () => settled++);
    expect(settled, 1);
    expect(find.text('tile 1'), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a long list builds only what is on the screen', (tester) async {
    final built = <int>{};
    final items = [for (var i = 0; i < 5000; i++) i];
    await _pump(tester, items, onBuilt: built.add);
    await _pump(tester, items.sublist(1), onBuilt: built.add);
    await tester.pumpAndSettle();
    expect(built.length, lessThan(40));
  });

  testWidgets('the last one, and all of them at once, can go', (tester) async {
    await _pump(tester, [0, 1, 2]);
    await _pump(tester, [0, 1]);
    await tester.pumpAndSettle();
    await _pump(tester, []);
    await tester.pumpAndSettle();
    expect(find.textContaining('tile'), findsNothing);
    await _pump(tester, [7]);
    await tester.pumpAndSettle();
    expect(find.text('tile 7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two with one id are refused', (tester) async {
    await _pump(tester, [1, 1]);
    expect(tester.takeException(), isAssertionError);
  });

  test('a style keeps what is not changed', () {
    const style = DominoListStyle(spacing: 3);
    expect(style.copyWith(reach: 2).spacing, 3);
    expect(style.copyWith(reach: 2).reach, 2);
    expect(() => DominoListStyle(angle: 2), throwsAssertionError);
  });

  testWidgets('plain texts need no idOf', (tester) async {
    Future<void> show(List<String> items) => tester.pumpWidget(
      MaterialApp(
        home: DominoList<String>(
          items: items,
          itemBuilder: (_, item, _) => SizedBox(height: 60, child: Text(item)),
        ),
      ),
    );
    await show(['a', 'b', 'c']);
    await show(['a', 'c']);
    await tester.pumpAndSettle();
    expect(find.text('b'), findsNothing);
    expect(find.text('c'), findsOneWidget);
  });
}
