import 'dart:io';

/// The sections of `lib/`. The same list, in the same spelling, is
/// `DesignCategory` in the studio app.
const sections = {
  'pages',
  'widgets',
  'buttons',
  'inputs',
  'navigation',
  'lists',
  'popups',
  'animations',
};

final _snakeCase = RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)*$');

/// The Dart libraries that work on every platform Flutter runs on.
const _dartLibraries = {
  'async',
  'collection',
  'convert',
  'core',
  'developer',
  'math',
  'typed_data',
  'ui',
};

/// A keyword followed directly by a string: `part of 'x'` is not one.
final _directive = RegExp(
  r'''\b(import|export|part)\s*(['"].*?);''',
  dotAll: true,
);

/// Strings come first, so a `//` inside one is not taken for a comment.
final _stringOrComment = RegExp(
  r'''('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*")|//[^\n]*|/\*.*?\*/''',
  dotAll: true,
);
final _quoted = RegExp(r'''['"]([^'"]+)['"]''');
final _asset = RegExp(
  r'''\b(Image\.asset|AssetImage|ExactAssetImage|rootBundle|DefaultAssetBundle|fromAsset|FontLoader|fontPackage)\b'''
  r'''|['"](assets|packages)/|\bpackage\s*:\s*['"]''',
);
final _font = RegExp(r'''\bfontFamily\s*:\s*['"](?!monospace['"])''');

/// Everything that would stop a design folder under [lib] from working once
/// it is copied, alone, into another project. Empty when all is well.
List<String> portabilityProblems(Directory lib) {
  final problems = _duplicateNames(lib);
  for (final entry in lib.listSync()) {
    final name = _nameOf(entry);
    if (entry is File) {
      problems.add('lib/$name: only section folders live in lib/');
    } else if (!sections.contains(name)) {
      problems.add('lib/$name: not a known section');
    } else {
      problems.addAll(_sectionProblems(entry as Directory, name));
    }
  }
  return problems;
}

/// A design's name is its id in the studio app, whatever its section.
List<String> _duplicateNames(Directory lib) {
  final seen = <String>{};
  return [
    for (final section in lib.listSync().whereType<Directory>())
      for (final design in section.listSync().whereType<Directory>())
        if (!seen.add(_nameOf(design)))
          '${_nameOf(design)}: the name of more than one design',
  ];
}

List<String> _sectionProblems(Directory section, String name) {
  final problems = <String>[];
  for (final entry in section.listSync()) {
    final design = _nameOf(entry);
    if (entry is Directory) {
      problems.addAll(_designProblems(entry, 'lib/$name/$design', design));
    } else if (design != '.gitkeep') {
      problems.add('lib/$name/$design: a design is a folder, not a file');
    }
  }
  return problems;
}

List<String> _designProblems(Directory folder, String path, String name) {
  final files = folder.listSync(recursive: true).whereType<File>().toList();
  return [
    if (!_snakeCase.hasMatch(name)) '$path: the folder name is not snake_case',
    if (!File('${folder.path}/$name.dart').existsSync())
      '$path: missing its entry file $name.dart',
    if (!File('${folder.path}/README.md').existsSync())
      '$path: missing its README.md',
    for (final file in files)
      if (file.path.endsWith('.dart'))
        ..._sourceProblems(file, folder, path)
      else if (_nameOf(file) != 'README.md')
        '$path/${_nameOf(file)}: only Dart files and README.md can be copied '
            'with no setup',
  ];
}

List<String> _sourceProblems(File file, Directory folder, String path) {
  final source = file.readAsStringSync().replaceAllMapped(
    _stringOrComment,
    (match) => match.group(1) ?? ' ',
  );
  final label = '$path/${_nameOf(file)}';
  return [
    for (final directive in _directive.allMatches(source))
      // A conditional import names more than one file.
      for (final quoted in _quoted.allMatches(directive.group(2)!))
        if (!_isPortable(quoted.group(1)!, file, folder))
          '$label: ${directive.group(1)} of ${quoted.group(1)} will not '
              'work in every project',
    if (_asset.hasMatch(source))
      '$label: uses an asset, which the other project will not have',
    if (_font.hasMatch(source))
      '$label: names a font, which the other project will not have',
  ];
}

bool _isPortable(String target, File from, Directory folder) {
  if (target.startsWith('dart:')) {
    return _dartLibraries.contains(target.substring('dart:'.length));
  }
  if (target.startsWith('package:')) {
    return target.startsWith('package:flutter/');
  }
  final root = folder.absolute.uri.normalizePath().path;
  return from.absolute.uri.resolve(target).path.startsWith(root);
}

String _nameOf(FileSystemEntity entity) =>
    entity.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);
