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

/// How the file of a design's example page ends.
const _exampleEnd = '_example.dart';

const _mediaAddress =
    'https://raw.githubusercontent.com/ao307/flutils_store/main/media';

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

/// The designs under [lib] whose README does not show `media/<design>.gif`, or
/// that have no such picture. A picture is not copied with the folder, so its
/// address in there is a whole one.
List<String> pictureProblems(Directory lib, Directory media) => [
  for (final section in lib.listSync().whereType<Directory>())
    for (final design in section.listSync().whereType<Directory>())
      ..._pictureProblems(design, _nameOf(design), media),
];

List<String> _pictureProblems(Directory folder, String name, Directory media) {
  final readme = File('${folder.path}/README.md');
  return [
    if (!File('${media.path}/$name.gif').existsSync())
      '$name: missing media/$name.gif, see tool/record_examples.dart',
    if (!readme.existsSync() ||
        !readme.readAsStringSync().contains('"$_mediaAddress/$name.gif"'))
      '$name: its README does not show $_mediaAddress/$name.gif',
  ];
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
    } else if (design.endsWith(_exampleEnd)) {
      problems.addAll(_exampleProblems(entry as File, 'lib/$name/$design'));
    } else if (design != '.gitkeep') {
      problems.add('lib/$name/$design: a design is a folder, not a file');
    }
  }
  return problems;
}

/// An example sits beside its design, not in it, and uses it as anyone would:
/// through its entry file alone. Copied beside the folder, it works as it is.
List<String> _exampleProblems(File file, String path) {
  final design = _nameOf(file).replaceFirst(_exampleEnd, '');
  final folder = Directory('${file.parent.path}/$design');
  if (!folder.existsSync()) return ['$path: there is no design $design'];
  return _sourceProblems(
    file,
    path,
    (target) => target == '$design/$design.dart' || _isAnywhere(target),
  );
}

List<String> _designProblems(Directory folder, String path, String name) {
  final files = folder.listSync(recursive: true).whereType<File>().toList();
  return [
    if (!_snakeCase.hasMatch(name)) '$path: the folder name is not snake_case',
    if (!File('${folder.path}/$name.dart').existsSync())
      '$path: missing its entry file $name.dart',
    if (!File('${folder.path}/README.md').existsSync())
      '$path: missing its README.md',
    if (!File('${folder.path}$_exampleEnd').existsSync())
      '$path: missing its example, $name$_exampleEnd beside the folder',
    for (final file in files)
      if (file.path.endsWith('.dart'))
        ..._sourceProblems(
          file,
          '$path/${_nameOf(file)}',
          (target) => _isPortable(target, file, folder),
        )
      else if (_nameOf(file) != 'README.md')
        '$path/${_nameOf(file)}: only Dart files and README.md can be copied '
            'with no setup',
  ];
}

List<String> _sourceProblems(
  File file,
  String label,
  bool Function(String target) isPortable,
) {
  final source = file.readAsStringSync().replaceAllMapped(
    _stringOrComment,
    (match) => match.group(1) ?? ' ',
  );
  return [
    for (final directive in _directive.allMatches(source))
      // A conditional import names more than one file.
      for (final quoted in _quoted.allMatches(directive.group(2)!))
        if (!isPortable(quoted.group(1)!))
          '$label: ${directive.group(1)} of ${quoted.group(1)} will not '
              'work in every project',
    if (_asset.hasMatch(source))
      '$label: uses an asset, which the other project will not have',
    if (_font.hasMatch(source))
      '$label: names a font, which the other project will not have',
  ];
}

/// Whether [target] is there in every Flutter project.
bool _isAnywhere(String target) => target.startsWith('dart:')
    ? _dartLibraries.contains(target.substring('dart:'.length))
    : target.startsWith('package:flutter/');

bool _isPortable(String target, File from, Directory folder) {
  if (target.startsWith('dart:') || target.startsWith('package:')) {
    return _isAnywhere(target);
  }
  final root = folder.absolute.uri.normalizePath().path;
  return from.absolute.uri.resolve(target).path.startsWith(root);
}

String _nameOf(FileSystemEntity entity) =>
    entity.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);
