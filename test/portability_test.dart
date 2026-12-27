import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/portability.dart';

const _readme = '# Glow button';
const _widget = "import 'package:flutter/material.dart';\n";

/// Writes [files] under a throwaway `lib/`, with the example of each design,
/// and returns what is wrong there.
List<String> _check(Map<String, String> files, {bool examples = true}) {
  final lib = Directory.systemTemp.createTempSync('portability_');
  addTearDown(() => lib.deleteSync(recursive: true));
  final all = {
    if (examples)
      for (final path in files.keys)
        if (path.split('/') case [final section, final design, _, ...])
          '$section/${design}_example.dart': _widget,
    ...files,
  };
  for (final MapEntry(key: path, value: content) in all.entries) {
    File('${lib.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }
  return portabilityProblems(lib);
}

/// A valid design whose entry file is [source].
List<String> _checkSource(String source) => _check({
  'buttons/glow_button/glow_button.dart': source,
  'buttons/glow_button/README.md': _readme,
});

void main() {
  test('every design in lib/ can be copied alone into any project', () {
    expect(portabilityProblems(Directory('lib')), isEmpty);
  });

  test('every section has its folder', () {
    for (final section in sections) {
      expect(Directory('lib/$section').existsSync(), isTrue, reason: section);
    }
  });

  group('the check accepts', () {
    test('Flutter, dart: and relative imports inside the folder', () {
      final problems = _check({
        'buttons/glow_button/glow_button.dart':
            "$_widget"
            "import 'dart:math';\n"
            "export 'src/glow_painter.dart';\n",
        'buttons/glow_button/src/glow_painter.dart':
            "$_widget"
            "import '../glow_button.dart';\n",
        'buttons/glow_button/README.md': _readme,
      });
      expect(problems, isEmpty);
    });

    test('comments and links that only look like a problem', () {
      expect(
        _checkSource(
          "$_widget"
          "// import 'package:gap/gap.dart';\n"
          "/// Not Image.asset.\n"
          "const link = 'https://example.com';\n",
        ),
        isEmpty,
      );
    });

    test('a library split with part and part of', () {
      final problems = _check({
        'buttons/glow_button/glow_button.dart':
            "${_widget}part 'glow_style.dart';\n",
        'buttons/glow_button/glow_style.dart': "part of 'glow_button.dart';\n",
        'buttons/glow_button/README.md': _readme,
      });
      expect(problems, isEmpty);
    });
  });

  test('every design shows itself moving in its README', () {
    expect(pictureProblems(Directory('lib'), Directory('media')), isEmpty);
  });

  test('a design with no picture is refused', () {
    final root = Directory.systemTemp.createTempSync('picture_');
    addTearDown(() => root.deleteSync(recursive: true));
    final lib = Directory('${root.path}/lib');
    Directory('${lib.path}/buttons/glow').createSync(recursive: true);
    expect(pictureProblems(lib, Directory('${root.path}/media')), hasLength(2));
  });

  group('the example of a design', () {
    List<String> check(String source) => _check({
      'buttons/glow_button/glow_button.dart': _widget,
      'buttons/glow_button/README.md': _readme,
      'buttons/glow_button_example.dart': source,
    });

    test('uses it through its entry file', () {
      expect(check("import 'glow_button/glow_button.dart';"), isEmpty);
      expect(check("import 'glow_button/src/a.dart';"), hasLength(1));
      expect(check("import 'package:gap/gap.dart';"), hasLength(1));
      expect(check("import 'dart:io';"), hasLength(1));
    });

    test('is there, and belongs to a design', () {
      expect(
        _check({
          'buttons/glow_button/glow_button.dart': _widget,
          'buttons/glow_button/README.md': _readme,
        }, examples: false),
        hasLength(1),
      );
      expect(_check({'buttons/lost_example.dart': _widget}), hasLength(1));
    });
  });

  group('the check refuses', () {
    test('another package', () {
      final problems = _checkSource("import 'package:gap/gap.dart';");
      expect(problems.single, contains('package:gap/gap.dart'));
    });

    test('this package by its own name, which breaks once copied', () {
      expect(
        _checkSource(
          "import 'package:flutils_store/buttons/glow_button/a.dart';",
        ),
        hasLength(1),
      );
    });

    test('a relative import that leaves the folder', () {
      expect(_checkSource("import '../other/other.dart';"), hasLength(1));
      expect(
        _checkSource("import '../glow_button_two/other.dart';"),
        hasLength(1),
      );
    });

    test('a package hidden in a conditional or multi-line import', () {
      expect(
        _checkSource(
          "import 'dart:math'\n    if (dart.library.io) 'package:x/x.dart';",
        ),
        hasLength(1),
      );
    });

    test('a package however the directive is written', () {
      for (final source in [
        "import'package:gap/gap.dart';",
        "import 'dart:math'; import 'package:gap/gap.dart';",
        "/* gap */ import 'package:gap/gap.dart';",
        "import /* gap */ 'package:gap/gap.dart';",
        "@Deprecated('x') import 'package:gap/gap.dart';",
      ]) {
        expect(_checkSource(source), hasLength(1), reason: source);
      }
    });

    test('a Dart library that is missing on some platforms', () {
      expect(_checkSource("import 'dart:io';"), hasLength(1));
      expect(_checkSource("import 'dart:html';"), hasLength(1));
    });

    test('a shader or a font the other project does not have', () {
      for (final source in [
        "final a = FragmentProgram.fromAsset('glow.frag');",
        "const a = TextStyle(fontFamily: 'Poppins');",
        "const a = TextStyle(fontFamily: f, package: 'flutils_store');",
      ]) {
        expect(_checkSource(source), hasLength(1), reason: source);
      }
    });

    test('one name in two sections', () {
      final problems = _check({
        for (final section in ['buttons', 'widgets']) ...{
          '$section/glow/glow.dart': _widget,
          '$section/glow/README.md': _readme,
        },
      });
      expect(problems.single, contains('glow'));
    });

    test('assets', () {
      expect(_checkSource("final a = Image.asset('x.png');"), hasLength(1));
      expect(_checkSource("const a = 'assets/x.svg';"), hasLength(1));
      expect(
        _check({
          'buttons/glow_button/glow_button.dart': _widget,
          'buttons/glow_button/README.md': _readme,
          'buttons/glow_button/glow.png': '',
        }),
        hasLength(1),
      );
    });

    test('a design with no entry file, no README or a bad name', () {
      expect(_check({'buttons/GlowButton/a.dart': _widget}), hasLength(3));
    });

    test('files and folders outside a section', () {
      expect(
        _check({'a.dart': '', 'misc/x/x.dart': '', 'buttons/b.dart': ''}),
        hasLength(3),
      );
    });
  });
}
