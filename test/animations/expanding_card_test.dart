import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/animations/expanding_card/expanding_card.dart';

const _page = Key('page');
const _cover = SizedBox(height: 180, child: Text('cover'));

Widget _longPage(BuildContext context, VoidCallback close) => Scaffold(
  key: _page,
  body: ListView(
    padding: EdgeInsets.zero,
    children: [
      const _Counter(),
      TextButton(onPressed: close, child: const Text('close')),
      for (var i = 0; i < 40; i++) ListTile(title: Text('row $i')),
    ],
  ),
);

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => _count++),
    child: Text('count $_count'),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  bool reduceMotion = false,
  TargetPlatform platform = TargetPlatform.android,
}) => tester.pumpWidget(
  MaterialApp(
    theme: ThemeData(platform: platform),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: Scaffold(
      body: Align(
        alignment: const Alignment(0, 0.6),
        child: SizedBox(width: 300, child: card),
      ),
    ),
  ),
);

Rect _onScreen(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

void main() {
  testWidgets('it opens from its place to the whole screen, and back', (
    tester,
  ) async {
    final events = <String>[];
    await _pump(
      tester,
      ExpandingCard(
        pageBuilder: _longPage,
        onOpened: () => events.add('opened'),
        onClosed: () => events.add('closed'),
        child: _cover,
      ),
    );
    final place = tester.getRect(find.byType(ExpandingCard));
    await tester.tap(find.byType(ExpandingCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    final first = _onScreen(tester, find.byKey(_page));
    expect(first.left, closeTo(place.left, 6));
    expect(first.top, closeTo(place.top, 10));
    await tester.pumpAndSettle();
    expect(
      _onScreen(tester, find.byKey(_page)),
      Offset.zero & const Size(800, 600),
    );
    expect(events, ['opened']);
    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    expect(find.byKey(_page), findsNothing);
    expect(find.text('cover').hitTestable(), findsOneWidget);
    expect(events, ['opened', 'closed']);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('pulled down from its top it closes, ${platform.name}', (
      tester,
    ) async {
      final controller = ExpandingCardController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        ExpandingCard(
          controller: controller,
          pageBuilder: _longPage,
          child: _cover,
        ),
        platform: platform,
      );
      controller.open();
      await tester.pumpAndSettle();

      // A little is not enough, and it comes back whole.
      final finger = await tester.startGesture(const Offset(400, 200));
      await finger.moveBy(const Offset(0, 30));
      await finger.moveBy(const Offset(0, 50));
      await tester.pump();
      expect(_onScreen(tester, find.byKey(_page)).width, lessThan(790));
      await tester.pump(const Duration(seconds: 1));
      await finger.up();
      await tester.pumpAndSettle();
      expect(_onScreen(tester, find.byKey(_page)).width, 800);
      expect(controller.isOpen, isTrue);

      // Down a list, a drag scrolls and pulls nothing.
      await tester.drag(find.byKey(_page), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.drag(find.byKey(_page), const Offset(0, 150));
      await tester.pumpAndSettle();
      expect(controller.isOpen, isTrue);
      await tester.fling(find.byKey(_page), const Offset(0, 500), 3000);
      await tester.pumpAndSettle();

      if (controller.isOpen) {
        await tester.timedDragFrom(
          const Offset(400, 100),
          const Offset(0, 260),
          const Duration(milliseconds: 400),
        );
        await tester.pumpAndSettle();
      }
      expect(controller.isOpen, isFalse);
      expect(find.byKey(_page), findsNothing);
    });
  }

  testWidgets('a pull taken back scrolls the page from where it was', (
    tester,
  ) async {
    await _pump(
      tester,
      const ExpandingCard(pageBuilder: _longPage, child: _cover),
    );
    await tester.tap(find.byType(ExpandingCard));
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(const Offset(400, 200));
    await finger.moveBy(const Offset(0, 100));
    await finger.moveBy(const Offset(0, -260));
    await tester.pump();
    expect(_onScreen(tester, find.byKey(_page)).width, 800);
    final list = tester.state<ScrollableState>(find.byType(Scrollable).last);
    expect(list.position.pixels, greaterThan(50));
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.byKey(_page), findsOneWidget);
  });

  testWidgets('closed while it still opens, it turns back with no jump', (
    tester,
  ) async {
    final controller = ExpandingCardController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      ExpandingCard(
        controller: controller,
        pageBuilder: _longPage,
        child: _cover,
      ),
    );
    controller.open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final before = _onScreen(tester, find.byKey(_page)).width;
    controller.close();
    await tester.pump();
    expect(_onScreen(tester, find.byKey(_page)).width, closeTo(before, 1));
    await tester.pumpAndSettle();
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets('a list that bounces by its own choice can be pulled', (
    tester,
  ) async {
    await _pump(
      tester,
      ExpandingCard(
        pageBuilder: (_, _) => Scaffold(
          key: _page,
          body: ListView(
            physics: const BouncingScrollPhysics(),
            children: const [Text('one')],
          ),
        ),
        child: _cover,
      ),
    );
    await tester.tap(find.byType(ExpandingCard));
    await tester.pumpAndSettle();
    await tester.timedDragFrom(
      const Offset(400, 100),
      const Offset(0, 60),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(_onScreen(tester, find.byKey(_page)).width, 800);
    await tester.timedDragFrom(
      const Offset(400, 100),
      const Offset(0, 300),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets('a page that does not scroll can be pulled too', (tester) async {
    await _pump(
      tester,
      ExpandingCard(
        pageBuilder: (_, _) => const Scaffold(key: _page, body: Text('short')),
        child: _cover,
      ),
    );
    await tester.tap(find.byType(ExpandingCard));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(400, 300), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets('a page that refuses to leave comes back whole', (tester) async {
    await _pump(
      tester,
      ExpandingCard(
        pageBuilder: (_, _) => const PopScope(
          canPop: false,
          child: Scaffold(key: _page, body: Text('unsaved')),
        ),
        child: _cover,
      ),
    );
    await tester.tap(find.byType(ExpandingCard));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(400, 300), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(_onScreen(tester, find.byKey(_page)).width, 800);
  });

  testWidgets('the page keeps its state all the way', (tester) async {
    await _pump(
      tester,
      const ExpandingCard(pageBuilder: _longPage, child: _cover),
    );
    await tester.tap(find.byType(ExpandingCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text('count 0'));
    await tester.pump();
    await tester.tap(find.text('close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('count 1'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a card removed while its page is open', (tester) async {
    final controller = ExpandingCardController();
    addTearDown(controller.dispose);
    late StateSetter update;
    var there = true;
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return there
              ? ExpandingCard(
                  controller: controller,
                  pageBuilder: _longPage,
                  child: _cover,
                )
              : const SizedBox();
        },
      ),
    );
    controller.open();
    await tester.pumpAndSettle();
    update(() => there = false);
    await tester.pump();
    await tester.tap(find.text('close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.byKey(_page), findsNothing);
  });

  testWidgets('the controller opens once and closes what is over it', (
    tester,
  ) async {
    final controller = ExpandingCardController();
    addTearDown(controller.dispose);
    var told = 0;
    controller.addListener(() => told++);
    expect(controller.open(), isFalse);
    await _pump(
      tester,
      ExpandingCard(
        enabled: false,
        controller: controller,
        pageBuilder: _longPage,
        child: _cover,
      ),
    );
    await tester.tap(find.byType(ExpandingCard));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
    expect(controller.open(), isTrue);
    expect(controller.open(), isFalse);
    await tester.pumpAndSettle();
    showDialog<void>(
      context: tester.element(find.byKey(_page)),
      builder: (_) => const Text('over'),
    );
    await tester.pumpAndSettle();
    expect(controller.close(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('over'), findsNothing);
    expect(find.byKey(_page), findsNothing);
    expect(told, 2);
  });

  testWidgets('it opens at once under "reduce motion"', (tester) async {
    await _pump(
      tester,
      const ExpandingCard(pageBuilder: _longPage, child: _cover),
      reduceMotion: true,
    );
    await tester.tap(find.byType(ExpandingCard));
    await tester.pump();
    await tester.pump();
    expect(_onScreen(tester, find.byKey(_page)).width, 800);
    expect(tester.hasRunningAnimations, isFalse);
  });

  test('a style refuses what cannot work, and copies with changes', () {
    expect(() => ExpandingCardStyle(pullDistance: 0), throwsAssertionError);
    expect(const ExpandingCardStyle().copyWith(radius: 3).radius, 3);
  });

  group('the ready page', () {
    const card = ExpandingCard(
      details: Text('the story'),
      child: SizedBox(width: 200, height: 100, child: Text('cover')),
    );

    testWidgets('has the card, the details and a way back', (tester) async {
      await _pump(tester, const Center(child: card));
      await tester.tap(find.text('cover'));
      await tester.pumpAndSettle();
      expect(find.text('the story').hitTestable(), findsOneWidget);
      final cover = tester.getRect(find.byType(AspectRatio));
      expect(cover.width / cover.height, closeTo(2, 0.01));
      expect(cover.width, tester.view.physicalSize.width / 3);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('the story'), findsNothing);
    });

    testWidgets('keeps the look and the direction around the card', (
      tester,
    ) async {
      await _pump(
        tester,
        Theme(
          data: ThemeData(colorSchemeSeed: Colors.red),
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: Center(child: card),
          ),
        ),
      );
      final around = Theme.of(tester.element(find.text('cover'))).colorScheme;
      await tester.tap(find.text('cover'));
      await tester.pumpAndSettle();
      final story = tester.element(find.text('the story'));
      expect(Directionality.of(story), TextDirection.rtl);
      expect(Theme.of(story).colorScheme.primary, around.primary);
    });

    testWidgets('follows what the page around it changes', (tester) async {
      var count = 0;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Center(
            child: ExpandingCard(
              details: TextButton(
                onPressed: () => setState(() => count++),
                child: Text('liked $count'),
              ),
              child: const SizedBox(
                width: 200,
                height: 100,
                child: Text('cover'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('cover'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('liked 0'));
      await tester.pumpAndSettle();
      expect(find.text('liked 1'), findsOneWidget);
    });

    testWidgets('a field in it stays over the keyboard', (tester) async {
      await _pump(
        tester,
        const Center(
          child: ExpandingCard(
            details: Column(children: [SizedBox(height: 900), TextField()]),
            child: SizedBox(width: 200, height: 100, child: Text('cover')),
          ),
        ),
      );
      await tester.tap(find.text('cover'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.showKeyboard(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(400),
      );
    });

    test('takes details or a page, not both and not none', () {
      expect(() => ExpandingCard(child: card), throwsAssertionError);
      expect(
        () => ExpandingCard(
          details: card,
          pageBuilder: (_, _) => card,
          child: card,
        ),
        throwsAssertionError,
      );
    });
  });
}
