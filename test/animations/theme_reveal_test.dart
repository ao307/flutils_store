import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutils_store/animations/theme_reveal/theme_reveal.dart';

/// An app written the way the README says.
class _App extends StatefulWidget {
  const _App({
    this.style = const ThemeRevealStyle(),
    this.reduceMotion = false,
    this.withReveal = true,
    this.lightIcon,
    this.darkIcon,
    this.iconBuilder,
    this.onCompleted,
  });

  final ThemeRevealStyle style;
  final bool reduceMotion;
  final bool withReveal;
  final Widget? lightIcon;
  final Widget? darkIcon;
  final ThemeRevealIconBuilder? iconBuilder;
  final VoidCallback? onCompleted;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  ThemeMode mode = ThemeMode.light;

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: ThemeData.light(),
    darkTheme: ThemeData.dark(),
    themeMode: mode,
    themeAnimationDuration: Duration.zero,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: widget.reduceMotion),
      child: widget.withReveal
          ? ThemeReveal(style: widget.style, child: child!)
          : child!,
    ),
    home: Scaffold(
      body: Center(
        child: ThemeRevealButton(
          tooltip: 'Switch theme',
          lightIcon: widget.lightIcon,
          darkIcon: widget.darkIcon,
          iconBuilder: widget.iconBuilder,
          onCompleted: widget.onCompleted,
          onChanged: (picked) => setState(() => mode = picked),
        ),
      ),
    ),
  );
}

/// An icon that reads its text only once, as an animated icon might.
class _Sticky extends StatefulWidget {
  const _Sticky(this.name);

  final String name;

  @override
  State<_Sticky> createState() => _StickyState();
}

class _StickyState extends State<_Sticky> {
  late final String _name = widget.name;

  @override
  Widget build(BuildContext context) => Text(_name);
}

final _oldLook = find.byWidgetPredicate(
  (widget) =>
      widget is CustomPaint &&
      widget.painter.runtimeType.toString() == '_OldLookPainter',
);

ThemeMode _mode(WidgetTester tester) =>
    tester.state<_AppState>(find.byType(_App)).mode;

Future<void> _tap(WidgetTester tester) async {
  await tester.tap(find.byType(ThemeRevealButton));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  for (final (name, shape) in <(String, ThemeRevealShape)>[
    ('circle', ThemeRevealStyle.circle),
    ('diamond', ThemeRevealStyle.diamond),
    ('star', ThemeRevealStyle.star),
  ]) {
    testWidgets('a tap spreads the other theme as a $name, both ways', (
      tester,
    ) async {
      await tester.pumpWidget(_App(style: ThemeRevealStyle(shape: shape)));
      for (final expected in [ThemeMode.dark, ThemeMode.light]) {
        await _tap(tester);
        expect(_mode(tester), expected);
        expect(_oldLook, findsOneWidget);
        await tester.pumpAndSettle();
        expect(_oldLook, findsNothing);
      }
    });

    test('a $name covers the circle it is asked to', () {
      const center = Offset(40, 70);
      final path = shape(center, 100);
      for (var degree = 0; degree < 360; degree++) {
        final edge = Offset.fromDirection(degree * 3.14159 / 180, 99.5);
        expect(path.contains(center + edge), isTrue, reason: '$degree');
      }
    });
  }

  testWidgets('a tap in the middle of it lands on the last choice', (
    tester,
  ) async {
    await tester.pumpWidget(const _App());
    await _tap(tester);
    await _tap(tester);
    await tester.pumpAndSettle();
    expect(_mode(tester), ThemeMode.light);
    expect(_oldLook, findsNothing);
  });

  testWidgets('turning the screen or leaving in the middle breaks nothing', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const _App());
    await _tap(tester);
    tester.view.physicalSize = const Size(1200, 2400);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('the theme changes at once under "reduce motion"', (
    tester,
  ) async {
    await tester.pumpWidget(const _App(reduceMotion: true));
    await _tap(tester);
    expect(_mode(tester), ThemeMode.dark);
    expect(_oldLook, findsNothing);
  });

  testWidgets('the button still switches with no ThemeReveal above', (
    tester,
  ) async {
    await tester.pumpWidget(const _App(withReveal: false));
    await _tap(tester);
    expect(_mode(tester), ThemeMode.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('your own two icons take turns', (tester) async {
    await tester.pumpWidget(
      const _App(
        lightIcon: Icon(Icons.wb_sunny),
        darkIcon: Icon(Icons.nightlight),
      ),
    );
    expect(find.byIcon(Icons.wb_sunny), findsOneWidget);
    expect(find.byIcon(Icons.nightlight), findsNothing);
    expect(find.byType(ThemeRevealIcon), findsNothing);
    await _tap(tester);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.wb_sunny), findsNothing);
    expect(find.byIcon(Icons.nightlight), findsOneWidget);
  });

  testWidgets('your own builder draws every moment from 0 to 1', (
    tester,
  ) async {
    final moments = <double>[];
    var completed = 0;
    await tester.pumpWidget(
      _App(
        iconBuilder: (context, moon) {
          moments.add(moon);
          return Text('$moon');
        },
        onCompleted: () => completed++,
      ),
    );
    await _tap(tester);
    expect(completed, 0);
    await tester.pumpAndSettle();
    expect(moments.first, 0);
    expect(moments.last, 1);
    expect(moments.where((moon) => moon > 0 && moon < 1), isNotEmpty);
    expect(completed, 1);
  });

  test('half a pair of icons, or a pair and a builder, is refused', () {
    const icon = SizedBox();
    expect(
      () => ThemeRevealButton(onChanged: null, lightIcon: icon),
      throwsAssertionError,
    );
    expect(
      () => ThemeRevealButton(
        onChanged: null,
        lightIcon: icon,
        darkIcon: icon,
        iconBuilder: (_, _) => icon,
      ),
      throwsAssertionError,
    );
  });

  testWidgets('a double tap changes once and completes once', (tester) async {
    var completed = 0;
    await tester.pumpWidget(_App(onCompleted: () => completed++));
    await tester.tap(find.byType(ThemeRevealButton));
    await tester.tap(find.byType(ThemeRevealButton));
    await tester.pump();
    expect(completed, 0);
    await tester.pumpAndSettle();
    expect(_mode(tester), ThemeMode.dark);
    expect(completed, 1);
  });

  testWidgets('onCompleted stays silent once the button is gone', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(_App(onCompleted: () => completed++));
    await _tap(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(completed, 0);
  });

  testWidgets('a curve that overshoots keeps the icon between 0 and 1', (
    tester,
  ) async {
    final moments = <double>[];
    await tester.pumpWidget(
      _App(
        style: const ThemeRevealStyle(curve: Curves.easeInOutBack),
        iconBuilder: (context, moon) {
          moments.add(moon);
          return Opacity(opacity: moon, child: const Text('icon'));
        },
      ),
    );
    await _tap(tester);
    await tester.pumpAndSettle();
    expect(moments.every((moon) => moon >= 0 && moon <= 1), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two icons of one kind keep their own state', (tester) async {
    await tester.pumpWidget(
      const _App(lightIcon: _Sticky('sun'), darkIcon: _Sticky('moon')),
    );
    await _tap(tester);
    await tester.pumpAndSettle();
    expect(find.text('moon'), findsOneWidget);
  });

  testWidgets('it can also go around MaterialApp', (tester) async {
    await tester.pumpWidget(
      const ThemeReveal(child: MaterialApp(home: Text('home'))),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a change made while the app is hidden is not kept waiting', (
    tester,
  ) async {
    await tester.pumpWidget(const _App());
    final context = tester.element(find.byType(ThemeRevealButton));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    var changed = false;
    ThemeReveal.run(context, () => changed = true);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(changed, isTrue);
  });

  testWidgets('run completes when the reveal ends', (tester) async {
    await tester.pumpWidget(const _App());
    var done = false;
    ThemeReveal.run(
      tester.element(find.byType(ThemeRevealButton)),
      () {},
      style: const ThemeRevealStyle(
        duration: Duration(seconds: 1),
        from: AlignmentDirectional.centerEnd,
      ),
    ).then((_) => done = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(done, isFalse);
    await tester.pumpAndSettle();
    expect(done, isTrue);
  });

  test('a style is compared by value and copied with changes', () {
    const style = ThemeRevealStyle();
    expect(style.copyWith(), style);
    expect(style.copyWith().hashCode, style.hashCode);
    expect(style.copyWith(shape: ThemeRevealStyle.star), isNot(style));
    expect(style.copyWith(curve: Curves.linear).curve, Curves.linear);
  });
}
