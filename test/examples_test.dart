import 'package:flutter/material.dart';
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

final _examples = <String, Widget>{
  'expanding_card': const ExpandingCardExample(),
  'theme_reveal': ThemeRevealExample(onChanged: (_) {}),
  'slide_to_confirm': const SlideToConfirmExample(),
  'liquid_nav_bar': const LiquidNavBarExample(),
  'stacked_cards': const StackedCardsExample(),
  'golden_crack': const GoldenCrackExample(),
  'stitched_frame': const StitchedFrameExample(),
  'sun_clock': const SunClockExample(),
  'domino_list': const DominoListExample(),
};

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  Size size = const Size(390, 844),
  double textScale = 1,
  TextDirection direction = TextDirection.ltr,
  Brightness brightness = Brightness.light,
}) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: ThemeData(brightness: brightness),
      builder: (context, child) => ThemeReveal(
        child: MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Directionality(textDirection: direction, child: child!),
        ),
      ),
      home: page,
    ),
  );
}

void main() {
  for (final MapEntry(key: name, value: page) in _examples.entries) {
    testWidgets('$name holds on every screen, both ways, in both modes', (
      tester,
    ) async {
      for (final (width, scale) in [
        (360.0, 1.0),
        (360.0, 1.6),
        (1280.0, 1.0),
      ]) {
        for (final direction in TextDirection.values) {
          for (final brightness in Brightness.values) {
            await _pump(
              tester,
              page,
              size: Size(width, 780),
              textScale: scale,
              direction: direction,
              brightness: brightness,
            );
            await tester.pump(const Duration(seconds: 1));
            expect(
              tester.takeException(),
              isNull,
              reason: '$width x$scale $direction $brightness',
            );
          }
        }
      }
    });
  }

  testWidgets('the checkout pays by card and declines the wallet', (
    tester,
  ) async {
    await _pump(tester, const SlideToConfirmExample());
    Future<void> slide() async {
      await tester.drag(
        find.byIcon(Icons.arrow_forward_rounded),
        const Offset(340, 0),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    await tester.tap(find.text('Wallet'));
    await slide();
    expect(find.textContaining('Not enough'), findsOneWidget);
    await tester.tap(find.text('Bank card'));
    await tester.pump(const Duration(milliseconds: 300));
    await slide();
    expect(find.textContaining('Not enough'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a wrong code breaks the field and the right one mends it', (
    tester,
  ) async {
    await _pump(tester, const GoldenCrackExample());
    Future<void> enter(String code) async {
      await tester.enterText(find.byType(TextField), code);
      await tester.tap(find.byTooltip('Open the door'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
    }

    await enter('1111');
    expect(find.textContaining('That is not it'), findsOneWidget);
    await enter('2468');
    expect(find.textContaining('Stronger'), findsOneWidget);
    expect(find.textContaining('That is not it'), findsNothing);
  });

  testWidgets('the album is sewn, cut, and sewn again to the end', (
    tester,
  ) async {
    await _pump(tester, const StitchedFrameExample());
    Future<void> watch(int seconds) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tap(find.text('Send the album'));
    await watch(2);
    expect(find.text('0 / 24'), findsNothing);
    await tester.tap(find.text('Cut the thread'));
    await watch(3);
    expect(find.text('0 / 24'), findsOneWidget);
    await tester.tap(find.text('Send it again'));
    await watch(9);
    expect(find.text('24 / 24'), findsOneWidget);
    expect(find.text('Tied and on its way'), findsOneWidget);
  });

  testWidgets('the table is booked for where the sun is', (tester) async {
    await _pump(tester, const SunClockExample());
    expect(find.text('Book for 9:30 AM'), findsOneWidget);
    await tester.drag(find.byType(SunClockDial), const Offset(120, 40));
    await tester.pumpAndSettle();
    expect(find.text('Book for 9:30 AM'), findsNothing);
  });

  testWidgets('a packed thing leaves and an undo brings it back', (
    tester,
  ) async {
    await _pump(tester, const DominoListExample());
    await tester.tap(find.byTooltip('Pack T-shirts'));
    await tester.pumpAndSettle();
    expect(find.text('T-shirts'), findsNothing);
    await tester.tap(find.byTooltip('Take the last one out'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('T-shirts')).dy,
      greaterThan(tester.getTopLeft(find.text('Passport')).dy),
    );
  });

  testWidgets('the bar changes the page', (tester) async {
    await _pump(tester, const LiquidNavBarExample());
    await tester.tap(find.bySemanticsLabel(RegExp('^Loved')));
    await tester.pumpAndSettle();
    expect(find.text('On repeat'), findsOneWidget);
  });

  testWidgets('a place opens and closes', (tester) async {
    await _pump(tester, const ExpandingCardExample());
    await tester.tap(find.text('Siwa'));
    await tester.pumpAndSettle();
    expect(find.text('Sunset over the dunes'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Sunset over the dunes'), findsNothing);
  });

  testWidgets('the balance follows the card', (tester) async {
    await _pump(tester, const StackedCardsExample());
    await tester.drag(find.text('Everyday'), const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(find.text(r'$960.00'), findsOneWidget);
    await tester.tap(find.text('Any card'));
    await tester.pumpAndSettle();
    expect(find.textContaining('capital of Japan'), findsOneWidget);
  });
}
