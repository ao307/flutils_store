import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/navigation/liquid_nav_bar/liquid_nav_bar.dart';
import 'package:flutils_store/navigation/liquid_nav_bar/src/liquid_bar.dart';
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
              LiquidNavItem(icon: Icon(Icons.mail), label: 'Mail', badge: 3),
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

  testWidgets('the drop takes the colour of its item on the way', (
    tester,
  ) async {
    const from = Color(0xFF102080);
    const to = Color(0xFFFFE070);
    Future<void> show(int index) => _pump(
      tester,
      Scaffold(
        bottomNavigationBar: LiquidNavBar(
          currentIndex: index,
          onChanged: (_) {},
          items: const [
            LiquidNavItem(icon: Icon(Icons.home), label: 'a', color: from),
            LiquidNavItem(icon: Icon(Icons.mail), label: 'b', color: to),
          ],
        ),
      ),
    );
    Color drop() => tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((box) => box.shape == BoxShape.circle)
        .color!;
    Color icon(IconData data) =>
        IconTheme.of(tester.element(find.byIcon(data).last)).color!;
    await show(0);
    expect(drop(), from);
    expect(icon(Icons.home), const Color(0xFFFFFFFF));
    await show(1);
    await tester.pump(const Duration(milliseconds: 310));
    expect(drop(), isNot(from));
    expect(drop(), isNot(to));
    final middle = drop();
    await show(0);
    expect(drop(), middle);
    await show(1);
    await tester.pumpAndSettle();
    expect(drop(), to);
    expect(icon(Icons.mail), const Color(0xFF16181D));
  });

  testWidgets('a floating bar stays narrow on a wide screen', (tester) async {
    const wide = Size(1200, 800);
    double width() => tester
        .getSize(
          find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint && widget.painter is LiquidBarPainter,
          ),
        )
        .width;
    await _pump(tester, const _Host(), size: wide);
    expect(width(), 480);
    await _pump(
      tester,
      const _Host(style: LiquidNavStyle(margin: EdgeInsets.zero, radius: 0)),
      size: wide,
    );
    expect(width(), 1200);
    await _pump(
      tester,
      const _Host(style: LiquidNavStyle(maxWidth: 600)),
      size: wide,
    );
    expect(width(), 600);
  });

  group('the whole screen', () {
    List<LiquidNavItem> pages(List<int> built) => [
      for (var i = 0; i < 3; i++)
        LiquidNavItem(
          icon: Icon(_icons[i]),
          label: 'item $i',
          page: Builder(
            builder: (context) {
              built.add(i);
              return ListView(
                children: [
                  for (var row = 0; row < 40; row++)
                    SizedBox(height: 50, child: Text('page $i row $row')),
                ],
              );
            },
          ),
        ),
    ];

    testWidgets('opens the pages by itself, each when it is needed', (
      tester,
    ) async {
      final built = <int>[];
      final opened = <int>[];
      await _pump(
        tester,
        LiquidNavBar(items: pages(built), onChanged: opened.add),
      );
      expect(built.toSet(), {0});
      await tester.tap(find.bySemanticsLabel('item 2'));
      await tester.pumpAndSettle();
      expect(built.toSet(), {0, 2});
      expect(opened, [2]);
      expect(find.text('page 2 row 0').hitTestable(), findsOneWidget);
      expect(find.text('page 0 row 0').hitTestable(), findsNothing);
      expect(find.semantics.byLabel('page 0 row 0'), findsNothing);
    });

    testWidgets('keeps each page as it was left, and goes to the top', (
      tester,
    ) async {
      await _pump(tester, LiquidNavBar(items: pages([])));
      await tester.drag(find.text('page 0 row 5'), const Offset(0, -400));
      await tester.pumpAndSettle();
      final left = tester.getTopLeft(find.text('page 0 row 12'));
      await tester.tap(find.bySemanticsLabel('item 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('item 0'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('page 0 row 12')), left);
      await tester.tap(find.bySemanticsLabel('item 0'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('page 0 row 0')).dy, 0);
    });

    testWidgets('ends a list clear of the bar and the drop', (tester) async {
      await _pump(tester, LiquidNavBar(items: pages([])));
      await tester.drag(find.text('page 0 row 5'), const Offset(0, -5000));
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(LiquidBar));
      expect(
        tester.getRect(find.text('page 0 row 39')).top + 50,
        lessThanOrEqualTo(bar.top - 32),
      );
    });

    testWidgets('changes at once under "reduce motion"', (tester) async {
      await _pump(
        tester,
        LiquidNavBar(items: pages([]), initialIndex: 1),
        reduceMotion: true,
      );
      await tester.tap(find.bySemanticsLabel('item 0'));
      await tester.pump();
      await tester.pump();
      final faded = tester.widgetList<Opacity>(
        find.ancestor(
          of: find.byType(ListView, skipOffstage: false),
          matching: find.byType(Opacity),
        ),
      );
      expect(faded.map((page) => page.opacity).toSet(), {0, 1});
      expect(find.text('page 0 row 0').hitTestable(), findsOneWidget);
    });

    testWidgets('stays on an item when there are fewer', (tester) async {
      await _pump(tester, LiquidNavBar(items: pages([]), initialIndex: 2));
      await _pump(tester, LiquidNavBar(items: pages([]).sublist(0, 2)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('page 1 row 0').hitTestable(), findsOneWidget);
    });

    testWidgets('can be moved from outside', (tester) async {
      final asked = <int>[];
      Future<void> show(int index) => _pump(
        tester,
        LiquidNavBar(
          items: pages([]),
          currentIndex: index,
          onChanged: asked.add,
        ),
      );
      await show(0);
      await tester.tap(find.bySemanticsLabel('item 2'));
      await tester.pumpAndSettle();
      expect(asked, [2]);
      expect(find.text('page 0 row 0').hitTestable(), findsOneWidget);
      await show(2);
      await tester.pumpAndSettle();
      expect(find.text('page 2 row 0').hitTestable(), findsOneWidget);
    });

    LiquidNavItem keyed(String name, {Widget? page}) => LiquidNavItem(
      icon: const Icon(Icons.home),
      label: name,
      page: KeyedSubtree(
        key: ValueKey(name),
        child:
            page ??
            ListView(
              // Its own, as many lists have.
              controller: ScrollController(),
              children: [
                for (var row = 0; row < 40; row++)
                  SizedBox(height: 50, child: Text('$name $row')),
              ],
            ),
      ),
    );

    testWidgets('a page with a key keeps its state when items move', (
      tester,
    ) async {
      final home = keyed('home');
      final me = keyed('me');
      await _pump(tester, LiquidNavBar(items: [home, me]));
      await tester.drag(find.text('home 5'), const Offset(0, -400));
      await tester.pumpAndSettle();
      final left = tester.getTopLeft(find.text('home 12'));
      await _pump(tester, LiquidNavBar(items: [keyed('new'), home, me]));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('home 12').hitTestable()), left);
      expect(find.text('new 0'), findsNothing);
    });

    testWidgets('items can be taken out of the same list', (tester) async {
      final items = [keyed('home'), keyed('me')];
      await _pump(tester, LiquidNavBar(items: items, initialIndex: 1));
      items.removeLast();
      await _pump(tester, LiquidNavBar(items: items));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('home 0').hitTestable(), findsOneWidget);
    });

    testWidgets(
      'a second tap works on a computer and with any controller',
      (tester) async {
        await _pump(tester, LiquidNavBar(items: [keyed('home'), ...pages([])]));
        for (final (name, first) in [
          ('home', 'home 0'),
          ('item 1', 'page 1 row 0'),
        ]) {
          await tester.tap(find.bySemanticsLabel(name));
          await tester.pumpAndSettle();
          await tester.drag(find.text(first), const Offset(0, -500));
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel(name));
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(find.text(first)).dy, 0);
        }
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.windows,
        TargetPlatform.iOS,
      }),
    );

    testWidgets('a floating button of a page is over the bar', (tester) async {
      await _pump(
        tester,
        LiquidNavBar(
          items: [
            keyed(
              'home',
              page: Scaffold(
                floatingActionButton: FloatingActionButton(onPressed: () {}),
              ),
            ),
          ],
        ),
      );
      expect(
        tester.getRect(find.byType(FloatingActionButton)).bottom,
        lessThan(tester.getRect(find.byType(LiquidBar)).top),
      );
    });

    testWidgets('leaves no room for the bar over the keyboard', (tester) async {
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      late double room;
      await _pump(
        tester,
        LiquidNavBar(
          items: [
            keyed(
              'home',
              page: Builder(
                builder: (context) {
                  room = MediaQuery.paddingOf(context).bottom;
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      );
      expect(room, 0);
    });

    testWidgets('refuses pages for some items only', (tester) async {
      await _pump(tester, LiquidNavBar(items: [...pages([]), ..._items(1)]));
      expect(tester.takeException(), isAssertionError);
    });
  });

  testWidgets('the bar alone keeps the chosen item by itself', (tester) async {
    await _pump(
      tester,
      Scaffold(bottomNavigationBar: LiquidNavBar(items: _items(3))),
    );
    await tester.tap(find.bySemanticsLabel('item 2'));
    await tester.pumpAndSettle();
    expect(_bar(tester).center + 16, closeTo(_x(tester, 2), 0.5));
  });

  testWidgets('a corner shows a count, a dot, your own, or nothing', (
    tester,
  ) async {
    const own = Icon(Icons.bolt);
    await _pump(
      tester,
      const Scaffold(
        bottomNavigationBar: LiquidNavBar(
          items: [
            LiquidNavItem(icon: Icon(Icons.home), label: 'a'),
            LiquidNavItem(icon: Icon(Icons.home), label: 'b', badge: 0),
            LiquidNavItem(icon: Icon(Icons.home), label: 'c', badge: 12),
            LiquidNavItem(icon: Icon(Icons.home), label: 'd', dot: true),
            LiquidNavItem(icon: Icon(Icons.home), label: 'e', badgeWidget: own),
          ],
        ),
      ),
    );
    expect(find.byType(Badge), findsNWidgets(2));
    expect(find.text('12'), findsOneWidget);
    expect(find.text('0'), findsNothing);
    expect(find.byIcon(Icons.bolt), findsOneWidget);
    expect(
      () => LiquidNavItem(icon: own, label: 'x', badge: -1),
      throwsAssertionError,
    );
  });

  testWidgets('it needs an item', (tester) async {
    await _pump(tester, const Scaffold(body: LiquidNavBar(items: [])));
    expect(tester.takeException(), isNotNull);
  });

  test('wrong values fail early', () {
    expect(() => LiquidNavStyle(dropSize: 0), throwsAssertionError);
    expect(const LiquidNavStyle().copyWith(radius: 4).radius, 4);
  });
}
