import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/inputs/sun_clock/sun_clock.dart';

class _Page extends StatefulWidget {
  const _Page({
    super.key,
    this.enabled = true,
    this.step = 5,
    this.reduceMotion = false,
    this.direction = TextDirection.ltr,
  });

  final bool enabled;
  final int step;
  final bool reduceMotion;
  final TextDirection direction;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  TimeOfDay time = const TimeOfDay(hour: 9, minute: 0);
  final List<TimeOfDay> told = [];
  final List<double> light = [];

  void goTo(TimeOfDay to) => setState(() => time = to);

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: widget.reduceMotion),
      child: Directionality(
        textDirection: widget.direction,
        child: Scaffold(
          body: SunClock(
            time: time,
            minuteStep: widget.step,
            onChanged: widget.enabled
                ? (picked) => setState(() {
                    told.add(picked);
                    time = picked;
                  })
                : null,
            child: ListView(
              children: [
                const SunClockDial(semanticLabel: 'Time'),
                const SunClockShadow(child: SizedBox(height: 80)),
                Builder(
                  builder: (context) {
                    light.add(SunClock.lightOf(context).minutes);
                    return const SizedBox(height: 900);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('the light', () {
    test('is highest at noon and midnight, and gone at the horizon', () {
      expect(const SunLight(720).height, closeTo(1, 1e-9));
      expect(const SunLight(0).height, closeTo(1, 1e-9));
      expect(const SunLight(360).strength, 0);
      expect(const SunLight(1080).strength, 0);
      expect(const SunLight(720).isNight, isFalse);
      expect(const SunLight(0).isNight, isTrue);
    });

    test('throws shadows away from where it stands', () {
      // Morning: the sun is on the left, so the shadow goes to the right.
      expect(const SunLight(540).across, lessThan(0));
      expect(const SunLight(540).shadow().dx, greaterThan(0));
      expect(const SunLight(960).across, greaterThan(0));
      expect(const SunLight(960).shadow().dx, lessThan(0));
      // The moon comes up on the left too.
      expect(const SunLight(1200).across, lessThan(0));
      // And all of it the other way from right to left.
      expect(const SunLight(540, rtl: true).shadow().dx, lessThan(0));
    });

    test('throws longer shadows the lower it is, up to a limit', () {
      double long(double minutes) =>
          SunLight(minutes).shadow(longest: 4).dx.abs();
      expect(long(480), greaterThan(long(600)));
      expect(long(600), greaterThan(long(700)));
      expect(long(365), lessThanOrEqualTo(4));
    });

    test('gives a time and colours at every minute', () {
      for (var minute = 0.0; minute <= 1440; minute += 7.5) {
        final light = SunLight(minute);
        expect(light.time.hour, inInclusiveRange(0, 23));
        expect(light.skyTop.a, 1);
        expect(light.wash.a, lessThan(0.6));
      }
      expect(const SunLight(1439.8).time, const TimeOfDay(hour: 0, minute: 0));
    });
  });

  final page = GlobalKey<_PageState>();

  testWidgets('the sun is dragged, in steps, and settles on one', (
    tester,
  ) async {
    await tester.pumpWidget(_Page(key: page, step: 15));
    final sky = tester.getRect(find.byType(SunClockDial));
    final finger = await tester.startGesture(
      sky.centerLeft + const Offset(120, 0),
    );
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(12, -2));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pumpAndSettle();
    final state = page.currentState!;
    expect(state.told, isNotEmpty);
    expect(state.told.every((time) => time.minute % 15 == 0), isTrue);
    expect(state.told.toSet(), hasLength(state.told.length));
    expect(state.time.hour, greaterThan(9));
    expect(
      state.light.last,
      closeTo(state.time.hour * 60 + state.time.minute, 1e-6),
    );
  });

  testWidgets('a finger up and down on the sky does not scroll the page', (
    tester,
  ) async {
    await tester.pumpWidget(_Page(key: page));
    final before = tester.getTopLeft(find.byType(SunClockDial));
    await tester.dragFrom(
      tester.getRect(find.byType(SunClockDial)).centerLeft +
          const Offset(60, 40),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(SunClockDial)), before);
    expect(page.currentState!.told, isNotEmpty);
  });

  testWidgets('it goes the other way from right to left', (tester) async {
    await tester.pumpWidget(_Page(key: page, direction: TextDirection.rtl));
    await tester.dragFrom(
      tester.getRect(find.byType(SunClockDial)).topRight +
          const Offset(-150, 120),
      const Offset(-100, -20),
    );
    await tester.pumpAndSettle();
    expect(page.currentState!.time.hour, greaterThan(9));
  });

  testWidgets('a new time from outside takes the short way, over midnight', (
    tester,
  ) async {
    await tester.pumpWidget(_Page(key: page));
    page.currentState!.goTo(const TimeOfDay(hour: 23, minute: 0));
    await tester.pumpAndSettle();
    page.currentState!.light.clear();
    page.currentState!.goTo(const TimeOfDay(hour: 1, minute: 0));
    await tester.pumpAndSettle();
    final light = page.currentState!.light;
    expect(light.length, greaterThan(5));
    expect(light.every((at) => at >= 1380 || at <= 60), isTrue);
    expect(light.last, 60);
    expect(page.currentState!.told, isEmpty);
  });

  testWidgets('reduce motion goes there at once', (tester) async {
    await tester.pumpWidget(_Page(key: page, reduceMotion: true));
    page.currentState!.goTo(const TimeOfDay(hour: 20, minute: 0));
    await tester.pump();
    expect(page.currentState!.light.last, 1200);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a touch does not stop a sun on its way', (tester) async {
    await tester.pumpWidget(_Page(key: page));
    page.currentState!.goTo(const TimeOfDay(hour: 15, minute: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(SunClockDial));
    await tester.pumpAndSettle();
    expect(page.currentState!.light.last, closeTo(902, 1e-6));
    expect(page.currentState!.told, isEmpty);
  });

  testWidgets('steps that come fast add up', (tester) async {
    await tester.pumpWidget(_Page(key: page));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 33));
    }
    await tester.pumpAndSettle();
    expect(page.currentState!.time, const TimeOfDay(hour: 9, minute: 50));
  });

  testWidgets('without onChanged it stays where it is', (tester) async {
    await tester.pumpWidget(_Page(key: page, enabled: false));
    await tester.drag(find.byType(SunClockDial), const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(page.currentState!.light.last, 540);
  });

  testWidgets('the arrow keys and a screen reader move it by a step', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_Page(key: page));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(page.currentState!.time, const TimeOfDay(hour: 9, minute: 5));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(page.currentState!.time, const TimeOfDay(hour: 9, minute: 0));
    final node = tester.getSemantics(find.bySemanticsLabel('Time'));
    expect(node.value, '9:00 AM');
    expect(node.increasedValue, '9:05 AM');
    tester.semantics.increase(find.semantics.byLabel('Time'));
    await tester.pumpAndSettle();
    expect(page.currentState!.time, const TimeOfDay(hour: 9, minute: 5));
    handle.dispose();
  });

  group('keeping the time itself', () {
    Future<void> clock(WidgetTester tester, SunClock clock) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: Center(child: clock)),
          ),
        );

    testWidgets('it starts, moves, tells, and shows the time', (tester) async {
      final told = <TimeOfDay>[];
      await clock(
        tester,
        SunClock(
          initialTime: const TimeOfDay(hour: 9, minute: 30),
          onChanged: told.add,
          child: const SunClockDial(),
        ),
      );
      expect(find.text('9:30 AM'), findsOneWidget);
      await tester.drag(find.byType(SunClockDial), const Offset(120, 40));
      await tester.pumpAndSettle();
      expect(find.text('9:30 AM'), findsNothing);
      final dial = tester.element(find.byType(SunClockDial));
      expect(SunClock.timeOf(dial), told.last);
      expect(find.text(told.last.format(dial)), findsOneWidget);
    });

    testWidgets('with nothing given it starts now and can be dragged', (
      tester,
    ) async {
      await clock(tester, const SunClock(child: SunClockDial()));
      final dial = tester.element(find.byType(SunClockDial));
      final before = SunClock.timeOf(dial);
      expect(before.minute % 5, 0);
      await tester.drag(find.byType(SunClockDial), const Offset(120, 40));
      await tester.pumpAndSettle();
      expect(SunClock.timeOf(dial), isNot(before));
    });

    testWidgets('the time can be left out, or replaced', (tester) async {
      const nine = TimeOfDay(hour: 9, minute: 2);
      await clock(tester, const SunClock(time: nine, child: SunClockDial()));
      expect(find.text('9:02 AM'), findsOneWidget);
      await clock(
        tester,
        const SunClock(time: nine, child: SunClockDial(showTime: false)),
      );
      expect(find.byType(Text), findsNothing);
      await clock(
        tester,
        const SunClock(
          time: nine,
          child: SunClockDial(child: Text('mine')),
        ),
      );
      expect(find.byType(Text), findsOneWidget);
    });
  });
}
