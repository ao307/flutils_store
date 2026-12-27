import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/buttons/slide_to_confirm/slide_to_confirm.dart';

const _still = SlideToConfirmStyle(shimmer: false);
const _arrow = Icons.arrow_forward_rounded;

Future<void> _pump(
  WidgetTester tester,
  Widget button, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  double textScale = 1,
  double width = 340,
}) => tester.pumpWidget(
  MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reduceMotion,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Directionality(textDirection: direction, child: child!),
    ),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: button),
      ),
    ),
  ),
);

void main() {
  testWidgets('sliding to the end runs the work, then ends with a tick', (
    tester,
  ) async {
    final work = Completer<void>();
    final controller = SlideToConfirmController();
    addTearDown(controller.dispose);
    final heard = <SlideToConfirmStatus>[];
    controller.addListener(() => heard.add(controller.status));
    var runs = 0;
    var finished = 0;
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        successLabel: const Text('paid'),
        style: _still,
        controller: controller,
        onConfirmed: () {
          runs++;
          return work.future;
        },
        onFinished: () => finished++,
      ),
    );
    await tester.drag(find.byIcon(_arrow), const Offset(320, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(runs, 1);
    expect(controller.status, SlideToConfirmStatus.loading);
    // Nothing starts it twice.
    expect(controller.confirm(), isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(finished, 0);
    work.complete();
    await tester.pumpAndSettle();
    expect(finished, 1);
    expect(runs, 1);
    expect(heard, [SlideToConfirmStatus.loading, SlideToConfirmStatus.success]);
  });

  testWidgets('let go too early it goes back, and reports its way', (
    tester,
  ) async {
    var runs = 0;
    final seen = <double>[];
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        style: _still,
        onConfirmed: () => runs++,
        onProgress: seen.add,
      ),
    );
    final home = tester.getCenter(find.byIcon(_arrow));
    await tester.drag(find.byIcon(_arrow), const Offset(150, 0));
    await tester.pumpAndSettle();
    expect(runs, 0);
    expect(seen.reduce((a, b) => a > b ? a : b), inInclusiveRange(0.3, 0.7));
    expect(seen.last, 0);
    expect(tester.getCenter(find.byIcon(_arrow)), home);
  });

  testWidgets('a tap shows that it slides, and confirms nothing', (
    tester,
  ) async {
    var runs = 0;
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        style: _still,
        onConfirmed: () => runs++,
      ),
    );
    final home = tester.getCenter(find.byIcon(_arrow));
    await tester.tap(find.byIcon(_arrow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getCenter(find.byIcon(_arrow)).dx, greaterThan(home.dx));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byIcon(_arrow)), home);
    expect(runs, 0);
  });

  testWidgets('it slides from the right in a right-to-left app', (
    tester,
  ) async {
    var runs = 0;
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        style: _still,
        onConfirmed: () => runs++,
      ),
      direction: TextDirection.rtl,
    );
    expect(tester.getCenter(find.byIcon(_arrow)).dx, greaterThan(400));
    await tester.drag(find.byIcon(_arrow), const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect(runs, 1);
  });

  testWidgets('work that throws takes it back, with the error handed over', (
    tester,
  ) async {
    final errors = <Object>[];
    final controller = SlideToConfirmController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        style: _still,
        controller: controller,
        onConfirmed: () async => throw StateError('no money'),
        onFailed: (error, _) => errors.add(error),
      ),
    );
    final home = tester.getCenter(find.byIcon(_arrow));
    controller.confirm();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(errors.single, isStateError);
    expect(controller.status, SlideToConfirmStatus.idle);
    expect(tester.getCenter(find.byIcon(_arrow)), home);
    expect(controller.confirm(), isTrue);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('an error nobody listens to is reported, not hidden', (
    tester,
  ) async {
    final controller = SlideToConfirmController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        style: _still,
        controller: controller,
        onConfirmed: () => throw StateError('no money'),
      ),
    );
    controller.confirm();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isStateError);
    await tester.pumpAndSettle();
  });

  testWidgets('the thumb stays under the finger', (tester) async {
    await _pump(
      tester,
      SlideToConfirm(label: const Text('Slide'), onConfirmed: () {}),
    );
    final icon = find.byIcon(Icons.arrow_forward_rounded);
    final before = tester.getCenter(icon);
    final finger = await tester.startGesture(before);
    for (var i = 0; i < 6; i++) {
      await finger.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    expect(tester.getCenter(icon).dx, closeTo(before.dx + 60, 1));
    await finger.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getCenter(icon).dx, closeTo(before.dx, 1));
  });

  testWidgets('nothing of the wait shows under the success', (tester) async {
    double shown(String text) => tester
        .widgetList<Opacity>(
          find.ancestor(of: find.text(text), matching: find.byType(Opacity)),
        )
        .fold(1, (all, layer) => all * layer.opacity);
    final controller = SlideToConfirmController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      SlideToConfirm(
        controller: controller,
        label: const Text('Slide'),
        successLabel: const Text('Done'),
        onConfirmed: () {},
      ),
    );
    controller.confirm();
    while (controller.status != SlideToConfirmStatus.success) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(shown('Slide'), 0);
    }
    expect(shown('Done'), 1);
  });

  testWidgets('resetAfter gives it back for another time', (tester) async {
    final seen = <double>[];
    final controller = SlideToConfirmController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        style: _still,
        controller: controller,
        onConfirmed: () {},
        onProgress: seen.add,
        resetAfter: const Duration(seconds: 3),
      ),
    );
    controller.confirm();
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(controller.status, SlideToConfirmStatus.success);
    expect(seen.last, 1);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(controller.status, SlideToConfirmStatus.idle);
    expect(seen.last, 0);
  });

  testWidgets('a reset, or leaving the page, in the middle of the work', (
    tester,
  ) async {
    final controller = SlideToConfirmController();
    addTearDown(controller.dispose);
    final works = <Completer<void>>[];
    var finished = 0;
    await _pump(
      tester,
      SlideToConfirm(
        label: const Text('pay'),
        style: _still,
        controller: controller,
        onConfirmed: () {
          works.add(Completer());
          return works.last.future;
        },
        onFinished: () => finished++,
      ),
    );
    controller.confirm();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    controller.reset();
    works.single.complete();
    await tester.pumpAndSettle();
    expect(controller.status, SlideToConfirmStatus.idle);
    controller.confirm();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
    works.last.complete();
    await tester.pumpAndSettle();
    expect(finished, 0);
    expect(controller.isAttached, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled it does not move, even under the finger', (
    tester,
  ) async {
    Widget button(bool enabled) => SlideToConfirm(
      label: const Text('pay'),
      style: _still,
      onConfirmed: enabled ? () => fail('ran') : null,
    );
    await _pump(tester, button(true));
    final home = tester.getCenter(find.byIcon(_arrow));
    final finger = await tester.startGesture(home);
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(200, 0));
    await tester.pump();
    await _pump(tester, button(false));
    await tester.pumpAndSettle();
    await finger.up();
    expect(tester.getCenter(find.byIcon(_arrow)), home);
    await tester.drag(find.byIcon(_arrow), const Offset(320, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.byIcon(_arrow)), home);
  });

  testWidgets('a screen reader and a keyboard can confirm', (tester) async {
    final handle = tester.ensureSemantics();
    var runs = 0;
    for (final act in ['reader', 'keyboard']) {
      await _pump(
        tester,
        SlideToConfirm(
          key: ValueKey(act),
          label: const Text('pay'),
          style: _still,
          onConfirmed: () => runs++,
        ),
      );
      if (act == 'reader') {
        tester.semantics.tap(find.semantics.byLabel('pay'));
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }
    expect(runs, 2);
    handle.dispose();
  });

  testWidgets('it holds large text, a dialog and "reduce motion"', (
    tester,
  ) async {
    await _pump(
      tester,
      const SlideToConfirm(
        label: Text('Slide to confirm the whole of this order'),
        successLabel: Text('Your order is on its way to you'),
        onConfirmed: _nothing,
      ),
      textScale: 2.5,
      width: 260,
      reduceMotion: true,
    );
    expect(tester.takeException(), isNull);
    expect(tester.hasRunningAnimations, isFalse);
    await _pump(
      tester,
      const AlertDialog(
        content: SlideToConfirm(label: Text('pay'), onConfirmed: _nothing),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('a style refuses what cannot work, and copies with changes', () {
    expect(() => SlideToConfirmStyle(confirmAt: 0), throwsAssertionError);
    expect(_still.copyWith(thumbSize: 60).shimmer, isFalse);
    expect(_still.copyWith(thumbSize: 60).thumbSize, 60);
  });
}

void _nothing() {}
