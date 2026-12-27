import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/navigation/liquid_nav_bar/liquid_nav_bar.dart';
import 'package:flutils_store/navigation/liquid_nav_bar/src/liquid_bar_painter.dart';

const _icons = [Icons.home, Icons.search, Icons.star, Icons.person, Icons.mail];

List<LiquidNavItem> _items(int count) => [
  for (var i = 0; i < count; i++)
    LiquidNavItem(icon: Icon(_icons[i]), label: 'item $i'),
];

class _Host extends StatefulWidget {
  const _Host({
    super.key,
    this.count = 4,
    this.style = const LiquidNavStyle(),
    this.onReselected,
  });

  final int count;
  final LiquidNavStyle style;
  final ValueChanged<int>? onReselected;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    bottomNavigationBar: LiquidNavBar(
      items: _items(widget.count),
      currentIndex: index,
      onChanged: (next) => setState(() => index = next),
      onReselected: widget.onReselected,
      style: widget.style,
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget host, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  double textScale = 1,
  Size size = const Size(390, 800),
  Brightness brightness = Brightness.light,
}) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduceMotion,
          textScaler: TextScaler.linear(textScale),
          padding: const EdgeInsets.only(bottom: 24),
        ),
        child: Directionality(textDirection: direction, child: child!),
      ),
      home: host,
    ),
  );
}

LiquidBarPainter _bar(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<LiquidBarPainter>()
    .single;

/// The icon at rest in the bar comes first, the one on the drop after it.
double _x(WidgetTester tester, int item) =>
    tester.getCenter(find.byIcon(_icons[item]).first).dx;

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('the drop goes to what is tapped, ${direction.name}', (
      tester,
    ) async {
      await _pump(tester, const _Host(), direction: direction);
      final start = _x(tester, 0);
      final goal = _x(tester, 2);
      expect(goal > start, direction == TextDirection.ltr);
      double drop() => _bar(tester).center + const LiquidNavStyle().margin.left;
      expect(drop(), closeTo(start, 0.5));
      await tester.tapAt(tester.getCenter(find.byIcon(_icons[2]).first));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 310));
      expect((drop() - start).abs(), greaterThan(20));
      expect((drop() - goal).abs(), greaterThan(20));
      expect(_bar(tester).open, lessThan(0.1));
      await tester.pumpAndSettle();
      expect(drop(), closeTo(goal, 0.5));
      expect(_bar(tester).open, 1);
    });
  }

  testWidgets('a new choice half way carries on from there', (tester) async {
    await _pump(tester, const _Host());
    await tester.tapAt(tester.getCenter(find.byIcon(_icons[3]).first));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final before = _bar(tester);
    await tester.tapAt(tester.getCenter(find.byIcon(_icons[1]).first));
    await tester.pump();
    final after = _bar(tester);
    expect(after.center, closeTo(before.center, 1));
    expect(after.open, closeTo(before.open, 0.05));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the chosen item tapped again says so', (tester) async {
    final again = <int>[];
    await _pump(tester, _Host(onReselected: again.add));
    await tester.tap(find.bySemanticsLabel('item 0'));
    expect(again, [0]);
  });

  testWidgets('a screen reader hears each item once', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, const _Host());
    for (var i = 0; i < 4; i++) {
      expect(find.semantics.byLabel('item $i'), findsOne);
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('item 0')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('a screen reader hears the badge with its item', (tester) async {
    final handle = tester.ensureSemantics();
    for (final chosen in [0, 1]) {
      await _pump(
        tester,
        Scaffold(
          bottomNavigationBar: LiquidNavBar(
            currentIndex: chosen,
            onChanged: (_) {},
            items: const [
              LiquidNavItem(icon: Icon(Icons.home), label: 'Home'),
              LiquidNavItem(
                icon: Icon(Icons.mail),
                label: 'Mail',
                badge: Badge(label: Text('3')),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel(RegExp(r'^Mail\s+3$')), findsOne);
    }
    handle.dispose();
  });

  testWidgets('it holds from one item to five, in every look', (tester) async {
    for (final count in [1, 2, 5]) {
      for (final labels in LiquidNavLabels.values) {
        for (final edge in [false, true]) {
          await _pump(
            tester,
            _Host(
              key: UniqueKey(),
              count: count,
              style: LiquidNavStyle(
                labels: labels,
                margin: edge
                    ? EdgeInsets.zero
                    : const EdgeInsets.fromLTRB(16, 0, 16, 12),
                radius: edge ? 0 : 28,
              ),
            ),
            textScale: 2,
            size: const Size(320, 640),
            brightness: edge ? Brightness.dark : Brightness.light,
          );
          await tester.tap(find.bySemanticsLabel('item ${count - 1}'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$count $labels');
        }
      }
    }
  });

  testWidgets('the edge stays inside the bar, corners included', (
    tester,
  ) async {
    await _pump(tester, const _Host(count: 5));
    final painter = _bar(tester);
    const size = Size(358, 66);
    final box = painter.outline(size).getBounds();
    expect(box.top, greaterThanOrEqualTo(0));
    expect(box.bottom, closeTo(size.height, 0.01));
    expect(box.right, closeTo(size.width, 0.01));
    // Under the drop the bar is open.
    expect(painter.outline(size).contains(Offset(painter.center, 10)), isFalse);
    expect(painter.outline(size).contains(Offset(painter.center, 50)), isTrue);
  });

  testWidgets('it changes at once under "reduce motion"', (tester) async {
    await _pump(tester, const _Host(), reduceMotion: true);
    await tester.tap(find.bySemanticsLabel('item 3'));
    await tester.pump();
    expect(_bar(tester).open, 1);
    expect(_bar(tester).center + 16, closeTo(_x(tester, 3), 0.5));
  });

  test('wrong values fail early', () {
    expect(
      () => LiquidNavBar(items: const [], currentIndex: 0, onChanged: (_) {}),
      throwsAssertionError,
    );
    expect(() => LiquidNavStyle(dropSize: 0), throwsAssertionError);
    expect(const LiquidNavStyle().copyWith(radius: 4).radius, 4);
  });
}
