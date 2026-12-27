import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _state = RegExp(
  r'class \w+[^{;]*?extends\s+State<[^{]*\{.*?^\}',
  multiLine: true,
  dotAll: true,
);

/// A field of a class, two spaces in, that is given a value where it is declared.
final _givenField = RegExp(
  r'^  (?!static\b|return\b|//|@)(?:(?:late|final|var)\s+)*'
  r'(?:[A-Za-z_][\w.]*(?:<[^;={]*>)?\??\s+)?\w+\s*=(?![=>])[^;]*;',
  multiLine: true,
);

/// A controller made where it is declared, in the code people copy.
final _givenController = RegExp(
  r'^(?:/// )?(?:late )?final (?:\w+ )?\w+ = \w*Controller\(',
  multiLine: true,
);

List<String> _offences(String source) => [
  for (final state in _state.allMatches(source))
    for (final field in _givenField.allMatches(state.group(0)!))
      field.group(0)!.trim(),
];

void main() {
  final files = [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File) file,
  ];

  test('a State gives its fields their first value in initState', () {
    expect([
      for (final file in files)
        if (file.path.endsWith('.dart'))
          for (final field in _offences(file.readAsStringSync()))
            '${file.path}: $field',
    ], isEmpty);
  });

  test('the samples make their controllers in initState', () {
    expect([
      for (final file in files)
        if (file.path.endsWith('.dart') || file.path.endsWith('.md'))
          for (final made in _givenController.allMatches(
            file.readAsStringSync(),
          ))
            '${file.path}: ${made.group(0)}',
    ], isEmpty);
  });

  test('the check knows one when it sees it', () {
    String state(String field) =>
        'class _A extends State<A> {\n  $field\n\n'
        '  void go() {\n    _open = true;\n  }\n}\n';
    for (final bad in [
      'bool _open = false;',
      'late int _kept = widget.index;',
      'final _text = TextEditingController();',
      'final Map<int, String> _names = {};',
      'final ValueNotifier<int> _news =\n      ValueNotifier(0);',
    ]) {
      expect(_offences(state(bad)), hasLength(1), reason: bad);
    }
    for (final good in [
      'late bool _open;',
      'late final AnimationController _move;',
      'Timer? _timer;',
      'static const _count = 3;',
      'bool get isOpen => _route != null;',
    ]) {
      expect(_offences(state(good)), isEmpty, reason: good);
    }
  });
}
