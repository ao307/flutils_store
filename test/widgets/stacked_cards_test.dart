import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/widgets/stacked_cards/stacked_cards.dart';

const _cardWidth = 300.0;

Widget _plain(BuildContext context, int index) => SizedBox(
  width: _cardWidth,
  height: 200,
  child: ColoredBox(color: Colors.blue, child: Text('card $index')),
);

Future<void> _pump(
  WidgetTester tester,
  Widget pile, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  ThemeData? theme,
}) => tester.pumpWidget(
  MaterialApp(
    theme: theme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Directionality(textDirection: direction, child: child!),
    ),
    home: Scaffold(body: Center(child: pile)),
  ),
);

/// The card that answers a finger.
Finder _front(int index) => find.text('card $index').hitTestable();

void main() {
  testWidgets('a long drag sends the card away and the next comes forward', (
    tester,
  ) async {
    final swiped = <(int, AxisDirection)>[];
    final fronts = <int?>[];
    await _pump(
      tester,
      StackedCards(
        itemCount: 5,
        itemBuilder: _plain,
        onSwiped: (index, direction) => swiped.add((index, direction)),
        onChanged: fronts.add,
      ),
    );
    expect(_front(0), findsOneWidget);
    await tester.drag(find.byType(StackedCards), const Offset(150, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(StackedCards), const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(swiped, [(0, AxisDirection.right), (1, AxisDirection.left)]);
    expect(fronts, [1, 2]);
    expect(_front(2), findsOneWidget);
  });

  testWidgets('a short, slow drag comes back; a flick goes', (tester) async {
    final swiped = <int>[];
    await _pump(
      tester,
      StackedCards(
        itemCount: 5,
        itemBuilder: _plain,
        onSwiped: (index, _) => swiped.add(index),
      ),
    );
    final home = tester.getCenter(find.text('card 0'));
    await tester.timedDrag(
      find.byType(StackedCards),
      const Offset(60, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(swiped, isEmpty);
    expect(tester.getCenter(find.text('card 0')), home);
    await tester.fling(find.byType(StackedCards), const Offset(60, 0), 1500);
    await tester.pumpAndSettle();
    expect(swiped, [0]);
  });

  testWidgets('the card follows the finger both ways, and a way that is not '
      'allowed sends nothing', (tester) async {
    final swiped = <int>[];
    await _pump(
      tester,
      StackedCards(
        itemCount: 5,
        itemBuilder: _plain,
        directions: const {AxisDirection.right},
        onSwiped: (index, _) => swiped.add(index),
      ),
    );
    final home = tester.getCenter(find.text('card 0'));
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(StackedCards)),
    );
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-200, 40));
    await tester.pump();
    final held = tester.getCenter(find.text('card 0'));
    expect(held.dx, lessThan(home.dx - 100));
    expect(held.dy, isNot(home.dy));
    await finger.up();
    await tester.pumpAndSettle();
    expect(swiped, isEmpty);
    expect(tester.getCenter(find.text('card 0')), home);
  });

  testWidgets('up and down work too', (tester) async {
    final swiped = <AxisDirection>[];
    await _pump(
      tester,
      StackedCards(
        itemCount: 3,
        itemBuilder: _plain,
        directions: AxisDirection.values.toSet(),
        onSwiped: (_, direction) => swiped.add(direction),
      ),
    );
    for (final way in const [Offset(0, -120), Offset(0, 120), Offset(150, 0)]) {
      await tester.drag(find.byType(StackedCards), way);
      await tester.pumpAndSettle();
    }
    expect(swiped, [AxisDirection.up, AxisDirection.down, AxisDirection.right]);
  });

  testWidgets('quick swipes one after another are all counted', (tester) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    await _pump(
      tester,
      StackedCards(itemCount: 3, itemBuilder: _plain, controller: cards),
    );
    for (var i = 0; i < 7; i++) {
      expect(cards.swipe(AxisDirection.left), isTrue);
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(cards.index, 7 % 3);
    await tester.pumpAndSettle();
    expect(_front(1), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('undo brings cards back, even one still on its way out', (
    tester,
  ) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    var told = 0;
    cards.addListener(() => told++);
    await _pump(
      tester,
      StackedCards(itemCount: 6, itemBuilder: _plain, controller: cards),
    );
    expect(cards.undo(), isFalse);
    cards.swipe(AxisDirection.right);
    await tester.pumpAndSettle();
    cards.swipe(AxisDirection.right);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final flying = tester.getCenter(find.text('card 1'));
    expect(cards.undo(), isTrue);
    await tester.pump();
    // It turns around where it is, with no jump.
    expect(
      (tester.getCenter(find.text('card 1')) - flying).distance,
      lessThan(1),
    );
    await tester.pumpAndSettle();
    expect(cards.undo(), isTrue);
    await tester.pumpAndSettle();
    expect(cards.index, 0);
    expect(cards.canUndo, isFalse);
    expect(_front(0), findsOneWidget);
    // Once when the pile appeared, then for each move.
    expect(told, 5);
  });

  testWidgets('without a loop it ends, and undo still works', (tester) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    final fronts = <int?>[];
    var finished = 0;
    await _pump(
      tester,
      StackedCards(
        itemCount: 2,
        itemBuilder: _plain,
        controller: cards,
        loop: false,
        empty: const Text('all done'),
        onChanged: fronts.add,
        onFinished: () => finished++,
      ),
    );
    cards.swipe(AxisDirection.left);
    await tester.pumpAndSettle();
    expect(finished, 0);
    cards.swipe(AxisDirection.left);
    await tester.pumpAndSettle();
    expect(finished, 1);
    expect(fronts, [1, null]);
    expect(find.text('all done'), findsOneWidget);
    expect(cards.swipe(AxisDirection.left), isFalse);
    cards.undo();
    await tester.pumpAndSettle();
    expect(find.text('all done'), findsNothing);
    expect(_front(1), findsOneWidget);
  });

  testWidgets('jumpTo puts an item in front and refuses a wrong one', (
    tester,
  ) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    await _pump(
      tester,
      StackedCards(itemCount: 5, itemBuilder: _plain, controller: cards),
    );
    cards.jumpTo(3);
    await tester.pump();
    expect(_front(3), findsOneWidget);
    expect(() => cards.jumpTo(5), throwsRangeError);
    await tester.pumpWidget(const SizedBox());
    expect(cards.isAttached, isFalse);
    expect(cards.swipe(AxisDirection.left), isFalse);
  });

  testWidgets('at rest no item is on two cards', (tester) async {
    for (final count in [1, 2, 3]) {
      await _pump(tester, StackedCards(itemCount: count, itemBuilder: _plain));
      for (var swipes = 0; swipes < 2; swipes++) {
        await tester.drag(find.byType(StackedCards), const Offset(150, 0));
        await tester.pumpAndSettle();
        for (var item = 0; item < count; item++) {
          expect(find.text('card $item'), findsOneWidget, reason: '$count');
        }
      }
    }
  });

  testWidgets('one card, two cards, none, and a list that changes', (
    tester,
  ) async {
    for (final count in [1, 2, 0, 3, 1]) {
      await _pump(tester, StackedCards(itemCount: count, itemBuilder: _plain));
      await tester.pump();
      if (count > 0) {
        await tester.drag(find.byType(StackedCards), const Offset(150, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull, reason: '$count');
    }
    await tester.pumpAndSettle();
  });

  for (final loop in [true, false]) {
    testWidgets('dropping each card once it is swiped skips none, '
        '${loop ? 'in a loop' : 'to the end'}', (tester) async {
      final cards = StackedCardsController();
      addTearDown(cards.dispose);
      var items = ['a', 'b', 'c', 'd'];
      final seen = <String>[];
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => StackedCards(
            itemCount: items.length,
            loop: loop,
            controller: cards,
            itemBuilder: (_, index) => Text(items[index]),
            onSwiped: (index, _) {
              seen.add(items[index]);
              setState(() => items = [...items]..removeAt(index));
            },
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        cards.swipe(AxisDirection.left);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        // It still flies out, though its item is gone.
        expect(find.text(seen.last), findsOneWidget);
        await tester.pumpAndSettle();
      }
      expect(seen, ['a', 'b', 'c', 'd']);
      expect(cards.index, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('turning the loop off keeps the card in front', (tester) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    StackedCards pile(bool loop) => StackedCards(
      itemCount: 5,
      itemBuilder: _plain,
      controller: cards,
      loop: loop,
    );
    await _pump(tester, pile(true));
    for (var i = 0; i < 7; i++) {
      cards.swipe(AxisDirection.left);
    }
    await tester.pumpAndSettle();
    await _pump(tester, pile(false));
    expect(cards.index, 2);
    expect(_front(2), findsOneWidget);
  });

  testWidgets('a counter beside the pile is right from the start, and when '
      'the list loads', (tester) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    Future<void> show(int count) => _pump(
      tester,
      Column(
        children: [
          ListenableBuilder(
            listenable: cards,
            builder: (_, _) => Text('now ${cards.index}'),
          ),
          StackedCards(
            itemCount: count,
            itemBuilder: _plain,
            controller: cards,
          ),
        ],
      ),
    );
    await show(0);
    await tester.pump();
    expect(find.text('now null'), findsOneWidget);
    await show(3);
    await tester.pump();
    expect(find.text('now 0'), findsOneWidget);
  });

  testWidgets('the Tab key reaches the front card only', (tester) async {
    final nodes = [FocusNode(), FocusNode(), FocusNode()];
    for (final node in nodes) {
      addTearDown(node.dispose);
    }
    await _pump(
      tester,
      StackedCards.children(
        children: [
          for (final node in nodes)
            TextButton(
              focusNode: node,
              onPressed: () {},
              child: const Text('x'),
            ),
        ],
      ),
    );
    expect(
      [for (final node in nodes) node.canRequestFocus],
      [true, false, false],
    );
  });

  testWidgets('a screen reader can move the pile', (tester) async {
    final handle = tester.ensureSemantics();
    final swiped = <AxisDirection>[];
    await _pump(
      tester,
      StackedCards(
        itemCount: 5,
        itemBuilder: _plain,
        onSwiped: (_, direction) => swiped.add(direction),
      ),
    );
    tester.semantics.scrollLeft(scrollable: find.semantics.byLabel('card 0'));
    await tester.pumpAndSettle();
    expect(swiped, [AxisDirection.left]);
    handle.dispose();
  });

  testWidgets('a card with no background is held by its empty part', (
    tester,
  ) async {
    final swiped = <int>[];
    await _pump(
      tester,
      StackedCards(
        itemCount: 5,
        itemBuilder: (_, index) => SizedBox(
          width: 300,
          height: 200,
          child: Align(alignment: Alignment.topLeft, child: Text('t$index')),
        ),
        onSwiped: (index, _) => swiped.add(index),
      ),
    );
    await tester.drag(find.byType(StackedCards), const Offset(150, 0));
    await tester.pumpAndSettle();
    expect(swiped, [0]);
  });

  testWidgets('items added after the end carry on from there', (tester) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    StackedCards pile(int count) => StackedCards(
      itemCount: count,
      itemBuilder: _plain,
      controller: cards,
      loop: false,
    );
    await _pump(tester, pile(1));
    cards.swipe(AxisDirection.left);
    await tester.pumpAndSettle();
    expect(cards.index, isNull);
    await _pump(tester, pile(3));
    expect(cards.index, 1);
  });

  testWidgets('cards of any size, state and content', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      StackedCards.children(
        children: [
          Container(
            color: Colors.amber,
            padding: const EdgeInsets.all(40),
            width: 300,
            child: const TextField(),
          ),
          ElevatedButton(onPressed: () => taps++, child: const Text('tap me')),
          const Icon(Icons.star, size: 180),
        ],
      ),
    );
    await tester.enterText(find.byType(TextField), 'kept');
    // By its edge: inside a text field a drag belongs to the text.
    final edge = tester.getTopLeft(find.byType(Container).first);
    await tester.dragFrom(edge + const Offset(20, 20), const Offset(150, 0));
    await tester.pump(const Duration(milliseconds: 60));
    // The same card, on its way out, with what was typed in it.
    expect(find.text('kept'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('tap me'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('it works in a lazy list, which still scrolls through it', (
    tester,
  ) async {
    await _pump(
      tester,
      ListView(
        children: [
          StackedCards(itemCount: 4, itemBuilder: _plain),
          const SizedBox(height: 2000),
        ],
      ),
    );
    await tester.drag(find.byType(StackedCards), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(_front(1), findsOneWidget);
    await tester.drag(find.byType(StackedCards), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels,
      greaterThan(50),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the overlay says where the card is going and how near', (
    tester,
  ) async {
    final seen = <(AxisDirection, double)>[];
    await _pump(
      tester,
      StackedCards(
        itemCount: 3,
        itemBuilder: _plain,
        overlayBuilder: (_, direction, progress) {
          seen.add((direction, progress));
          return const Text('over');
        },
      ),
    );
    expect(find.text('over'), findsNothing);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(StackedCards)),
    );
    // Letting go sends it away at 0.3 of its width: this is half the way.
    await finger.moveBy(const Offset(_cardWidth * 0.15, 0));
    await tester.pump();
    expect(find.text('over'), findsOneWidget);
    expect(seen.last.$1, AxisDirection.right);
    expect(seen.last.$2, closeTo(0.5, 0.01));
    await finger.moveBy(const Offset(200, 0));
    await tester.pump();
    expect(seen.last.$2, 1);
    await finger.moveBy(const Offset(-240, 0));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(_front(0), findsOneWidget);
  });

  testWidgets('disabled in the middle of a drag, the card goes home', (
    tester,
  ) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    StackedCards pile(bool enabled) => StackedCards(
      itemCount: 5,
      itemBuilder: _plain,
      enabled: enabled,
      controller: cards,
    );
    await _pump(tester, pile(true));
    final home = tester.getCenter(find.text('card 0'));
    final finger = await tester.startGesture(home);
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(80, 0));
    await tester.pump();
    await _pump(tester, pile(false));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('card 0')), home);
    await finger.up();
    await tester.drag(find.byType(StackedCards), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(cards.index, 0);
    expect(cards.swipe(AxisDirection.right), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('the edges behind stick out by peek, on the end side', (
    tester,
  ) async {
    for (final (direction, sign) in [
      (TextDirection.ltr, 1),
      (TextDirection.rtl, -1),
    ]) {
      await _pump(
        tester,
        StackedCards(
          itemCount: 3,
          style: const StackedCardsStyle(peek: Offset(20, 0)),
          itemBuilder: (_, index) => SizedBox(
            key: ValueKey('box $index'),
            width: _cardWidth,
            height: 200,
          ),
        ),
        direction: direction,
      );
      Rect box(int index) {
        final render = tester.renderObject<RenderBox>(
          find.byKey(ValueKey('box $index')),
        );
        return MatrixUtils.transformRect(
          render.getTransformTo(null),
          Offset.zero & render.size,
        );
      }

      final sticksOut = sign > 0
          ? box(1).right - box(0).right
          : box(0).left - box(1).left;
      expect(sticksOut, closeTo(20, 0.01), reason: '$direction');
      final pile = tester.getRect(find.byType(StackedCards));
      expect(pile.width, _cardWidth + 40);
    }
  });

  testWidgets('cards change places at once under "reduce motion"', (
    tester,
  ) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    await _pump(
      tester,
      StackedCards(itemCount: 3, itemBuilder: _plain, controller: cards),
      reduceMotion: true,
    );
    cards.swipe(AxisDirection.left);
    await tester.pump();
    await tester.pump();
    expect(_front(1), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('only the front card is read out', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, StackedCards(itemCount: 3, itemBuilder: _plain));
    expect(find.semantics.byLabel('card 0'), findsOne);
    expect(find.semantics.byLabel('card 1'), findsNothing);
    handle.dispose();
  });

  testWidgets('leaving the page in the middle of it breaks nothing', (
    tester,
  ) async {
    final cards = StackedCardsController();
    addTearDown(cards.dispose);
    await _pump(
      tester,
      StackedCards(itemCount: 3, itemBuilder: _plain, controller: cards),
    );
    cards.swipe(AxisDirection.left);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final theme in [ThemeData.light(), ThemeData.dark()]) {
    for (final direction in TextDirection.values) {
      testWidgets('the bank card holds large text in ${theme.brightness.name}, '
          '${direction.name}', (tester) async {
        await _pump(
          tester,
          const SizedBox(
            width: 260,
            child: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(2)),
              child: SingleChildScrollView(
                child: StackedBankCard(
                  bank: 'A bank with quite a long name',
                  number: '**** 4821',
                  holder: 'Somebody With A Long Name',
                  expiry: '08/29',
                ),
              ),
            ),
          ),
          direction: direction,
          theme: theme,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('the texts read on a bank card of any colour', (tester) async {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance() + .05, b.computeLuminance() + .05);
      return x > y ? x / y : y / x;
    }

    for (final color in [...Colors.primaries, Colors.white, Colors.black]) {
      await _pump(
        tester,
        StackedBankCard(bank: 'Bank', number: '1', color: color),
      );
      final ink = tester.widget<Text>(find.text('Bank')).style!.color!;
      final box =
          tester.widget<Container>(find.byType(Container).first).decoration!
              as BoxDecoration;
      for (final end in box.gradient!.colors) {
        expect(contrast(ink, end), greaterThanOrEqualTo(4.5), reason: '$color');
      }
    }
  });

  testWidgets('the bank card has the proportions of a real one', (
    tester,
  ) async {
    await _pump(
      tester,
      const UnconstrainedBox(
        child: StackedBankCard(bank: 'Bank', number: '**** 4821'),
      ),
    );
    final size = tester.getSize(find.byType(StackedBankCard));
    expect(size.width / size.height, closeTo(1.586, 0.01));
  });

  test('a style is copied with changes, and refuses what cannot be drawn', () {
    const style = StackedCardsStyle();
    final changed = style.copyWith(visibleCount: 5, fanStep: 0.1);
    expect(changed.visibleCount, 5);
    expect(changed.fanStep, 0.1);
    expect(changed.peek, style.peek);
    expect(() => StackedCardsStyle(visibleCount: 0), throwsAssertionError);
    expect(
      () => StackedCardsStyle(visibleCount: 4, scaleStep: 0.3),
      throwsAssertionError,
    );
  });
}
