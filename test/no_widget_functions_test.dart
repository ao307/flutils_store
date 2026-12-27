import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A function that returns a widget has no element of its own: it runs again
/// with every rebuild around it and can never be `const`. Only
/// `build` may, and the two that a `PageRoute` has to override.
final _widgetFunction = RegExp(
  r'^\s*(?:static\s+)?(?:List<Widget>|(?:\w*Widget))\??\s+'
  r'(?!(?:build|buildPage|buildTransitions|Function)\b)\w+\s*(?:\(|=>)|^\s*(?:static\s+)?Widget\??\s+get\s',
  multiLine: true,
);

void main() {
  test('every piece of UI is a widget class, never a function', () {
    final offences = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in _widgetFunction.allMatches(
            file.readAsStringSync(),
          ))
            '${file.path}: ${match.group(0)!.trim()}',
    ];
    expect(offences, isEmpty);
  });

  test('the check knows one when it sees it', () {
    for (final bad in [
      'Widget _header() {',
      '  Widget header(BuildContext context) => const Text();',
      '  static List<Widget> _rows() => [];',
      '  Widget get _footer => const Text();',
    ]) {
      expect(_widgetFunction.hasMatch(bad), isTrue, reason: bad);
    }
    for (final good in [
      '  Widget build(BuildContext context) {',
      '    Widget Function(BuildContext context, double moon);',
      '  final Widget child;',
    ]) {
      expect(_widgetFunction.hasMatch(good), isFalse, reason: good);
    }
  });
}
